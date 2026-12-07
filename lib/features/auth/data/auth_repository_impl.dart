import 'package:path_finder/core/errors/app_exception.dart';
import 'package:path_finder/features/auth/domain/auth_repository.dart';
import 'package:path_finder/features/auth/domain/entities/auth_session.dart';
import 'package:path_finder/features/auth/domain/entities/auth_user.dart';

import 'auth_local_source.dart';
import 'auth_remote_source.dart';
import 'models/login_request.dart';
import 'models/register_request.dart';
import 'models/forgot_password_request.dart';
import 'models/verify_reset_code_request.dart';
import 'models/reset_password_request.dart';
import 'models/user_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({required this.remoteSource, required this.localSource});

  final AuthRemoteSource remoteSource;
  final AuthLocalSource localSource;

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    final request = LoginRequest(
      email: email,
      password: password,
      rememberMe: rememberMe,
    );

    final response = await remoteSource.login(request);
    final data = response.data!;
    final session = data.toEntity();
    if (!session.user.canUseMobile) {
      throw UnauthorizedException(
        statusCode: 403,
        message: session.user.isAdmin
            ? 'Akun admin tidak dapat masuk melalui aplikasi. Silakan masuk melalui website PathFinder.'
            : 'Peran akun ini tidak didukung di aplikasi PathFinder.',
      );
    }
    if (session.token.trim().isEmpty) {
      throw const UnauthorizedException();
    }

    await localSource.saveSession(token: data.token, user: data.user);
    await localSource.setRememberMe(rememberMe);

    return session;
  }

  @override
  Future<AuthSession?> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    final request = RegisterRequest(
      name: name,
      email: email,
      password: password,
      passwordConfirmation: passwordConfirmation,
    );

    await remoteSource.register(request);

    // Backend Go tidak menerbitkan token pada register, jadi sesi dibentuk
    // lewat login otomatis. Bila langkah ini gagal, akun tetap sudah dibuat:
    // kembalikan `null` agar UI meminta pengguna masuk manual.
    try {
      return await login(email: email, password: password);
    } on AppException {
      return null;
    }
  }

  @override
  Future<void> verifyMitraInvitation(String code) =>
      remoteSource.verifyMitraInvitation(code);

  @override
  Future<AuthSession> claimMitraInvitation({
    required String code,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    final data = await remoteSource.claimMitraInvitation(
      code: code,
      email: email,
      password: password,
      confirmPassword: confirmPassword,
    );
    final session = data.toEntity();
    if (!session.user.isMitra ||
        session.user.id.trim().isEmpty ||
        session.user.email.toLowerCase() != email.toLowerCase() ||
        session.token.trim().isEmpty) {
      throw const UnauthorizedException(
        message: 'Sesi mitra dari server tidak valid.',
      );
    }
    await localSource.setRememberMe(false);
    await localSource.saveSession(token: data.token, user: data.user);
    return session;
  }

  @override
  Future<void> saveToken(String token) async {
    await localSource.saveToken(token);
  }

  @override
  Future<String?> getToken() async {
    return (await getCurrentSession())?.token;
  }

  @override
  Future<void> saveUser(AuthUser user) async {
    await localSource.saveUser(UserModel.fromEntity(user));
  }

  @override
  Future<AuthUser?> getUser() async {
    final userModel = await localSource.getUser();
    return userModel?.toEntity();
  }

  @override
  Future<void> clearSession() async {
    await localSource.clearSession();
  }

  @override
  Future<AuthSession?> getCurrentSession() async {
    final token = await localSource.getToken();
    final userModel = await localSource.getUser();

    final user = userModel?.toEntity();
    if (token == null ||
        token.trim().isEmpty ||
        user == null ||
        !user.canUseMobile) {
      if (token != null || userModel != null) await localSource.clearSession();
      return null;
    }

    return AuthSession(token: token, user: user);
  }

  @override
  Future<AuthUser?> validateCurrentSession() async {
    final session = await getCurrentSession();
    if (session == null) return null;

    try {
      final userModel = await remoteSource.getCurrentUser(token: session.token);
      final user = userModel.toEntity();
      if (!user.canUseMobile) {
        await localSource.clearSession();
        return null;
      }
      await localSource.saveUser(userModel);
      return user;
    } on UnauthorizedException {
      await localSource.clearSession();
      return null;
    } on AppException {
      // Keep the stored session for the next launch, but don't use it unverified.
      return null;
    }
  }

  @override
  Future<void> forgotPassword(String email) async {
    final request = ForgotPasswordRequest(email: email);
    await remoteSource.forgotPassword(request);
  }

  @override
  Future<bool> verifyResetCode({
    required String email,
    required String code,
  }) async {
    final request = VerifyResetCodeRequest(email: email, code: code);
    return await remoteSource.verifyResetCode(request);
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String password,
    required String confirmPassword,
  }) async {
    final request = ResetPasswordRequest(
      email: email,
      code: code,
      password: password,
      confirmPassword: confirmPassword,
    );
    await remoteSource.resetPassword(request);
  }
}
