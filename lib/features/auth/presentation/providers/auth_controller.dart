import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:path_finder/features/auth/domain/entities/auth_session.dart';
import 'package:path_finder/features/auth/domain/entities/auth_user.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/notifications/fcm_lifecycle.dart';
import '../../../../core/notifications/notification_providers.dart';
import 'auth_providers.dart';

part 'auth_controller.g.dart';

@Riverpod(keepAlive: true)
class AuthController extends _$AuthController {
  @override
  FutureOr<AuthSession?> build() async {
    final repository = ref.watch(authRepositoryProvider);
    if (await repository.validateCurrentSession() == null) return null;
    return repository.getCurrentSession();
  }

  Future<AuthSession?> login({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    if (state.isLoading) {
      await future.then<void>((_) {}, onError: (Object _) {});
    }
    if (!ref.mounted) return null;
    state = const AsyncLoading();
    final repository = ref.read(authRepositoryProvider);

    final result = await AsyncValue.guard(() async {
      return await repository.login(
        email: email,
        password: password,
        rememberMe: rememberMe,
      );
    });

    if (!ref.mounted) return null;

    state = result;

    if (state.hasError) {
      throw state.error!;
    }

    return state.value;
  }

  /// Mendaftarkan akun baru lalu langsung membentuk sesi lewat login otomatis.
  ///
  /// Mengembalikan `null` bila akun berhasil dibuat tetapi sesi gagal dibuat,
  /// sehingga UI dapat mengarahkan pengguna ke halaman login terlebih dahulu.
  Future<AuthSession?> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    if (state.isLoading) {
      await future.then<void>((_) {}, onError: (Object _) {});
    }
    if (!ref.mounted) return null;
    state = const AsyncLoading();
    final repository = ref.read(authRepositoryProvider);

    final result = await AsyncValue.guard(() async {
      return await repository.register(
        name: name,
        email: email,
        password: password,
        passwordConfirmation: passwordConfirmation,
      );
    });

    if (!ref.mounted) return null;

    state = result;

    if (state.hasError) {
      throw state.error!;
    }

    return state.value;
  }

  Future<void> verifyMitraInvitation(String code) async {
    if (state.isLoading || state.asData?.value != null) {
      throw const UnauthorizedException(
        message: 'Keluar sebelum memakai undangan.',
      );
    }
    await ref.read(authRepositoryProvider).verifyMitraInvitation(code);
  }

  Future<void> claimMitraInvitation({
    required String code,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    if (state.isLoading || state.asData?.value != null) {
      throw const UnauthorizedException(
        message: 'Keluar sebelum memakai undangan.',
      );
    }
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      return ref
          .read(authRepositoryProvider)
          .claimMitraInvitation(
            code: code,
            email: email,
            password: password,
            confirmPassword: confirmPassword,
          );
    });
    if (!ref.mounted) return;
    state = result;
    if (result.hasError) throw result.error!;
  }

  bool applyMitraProfile(AuthSession expected, AuthUser user) {
    if (!identical(state.asData?.value, expected) ||
        !expected.user.isMitra ||
        !user.isMitra ||
        user.id != expected.user.id) {
      return false;
    }
    // Restore always verifies /api/auth/me before exposing the cached session.
    if (user != expected.user) {
      state = AsyncData(AuthSession(token: expected.token, user: user));
    }
    return true;
  }

  Future<void> logout() async {
    if (state.isLoading) {
      await future.then<void>((_) {}, onError: (Object _) {});
    }
    if (!ref.mounted) return;
    final previousSession = state.asData?.value;
    state = const AsyncLoading();
    final repository = ref.read(authRepositoryProvider);
    final result = await AsyncValue.guard(() async {
      if (previousSession != null && previousSession.user.isMahasiswa) {
        try {
          await ref
              .read(fcmRemoteSourceProvider)
              .deleteToken(accessToken: previousSession.token)
              .timeout(const Duration(seconds: 3));
        } catch (_) {}
        try {
          await ref
              .read(fcmServiceProvider)
              .deleteToken()
              .timeout(const Duration(seconds: 2));
        } catch (_) {}
      }
      await repository.clearSession();
      return null;
    });

    if (!ref.mounted) return;

    state = result;
  }

  Future<void> forgotPassword(String email) async {
    final repository = ref.read(authRepositoryProvider);
    await repository.forgotPassword(email);
  }

  Future<bool> verifyResetCode({
    required String email,
    required String code,
  }) async {
    final repository = ref.read(authRepositoryProvider);
    return await repository.verifyResetCode(email: email, code: code);
  }

  Future<void> resetPassword({
    required String email,
    required String code,
    required String password,
    required String confirmPassword,
  }) async {
    final repository = ref.read(authRepositoryProvider);
    await repository.resetPassword(
      email: email,
      code: code,
      password: password,
      confirmPassword: confirmPassword,
    );
  }
}
