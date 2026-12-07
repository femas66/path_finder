import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_finder/app/router.dart';
import 'package:path_finder/features/auth/data/auth_local_source.dart';
import 'package:path_finder/features/auth/data/auth_remote_source.dart';
import 'package:path_finder/features/auth/data/auth_repository_impl.dart';
import 'package:path_finder/features/auth/presentation/providers/auth_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final (String? role, String? message, String expected) in [
    ('mitra', null, AppRoutePaths.companyDashboard),
    ('mahasiswa', null, AppRoutePaths.dashboard),
    (
      'admin',
      'Akun admin tidak dapat masuk melalui aplikasi. Silakan masuk melalui website PathFinder.',
      AppRoutePaths.login,
    ),
    (
      'unknown',
      'Peran akun ini tidak didukung di aplikasi PathFinder.',
      AppRoutePaths.login,
    ),
    (null, 'email atau password salah', AppRoutePaths.login),
  ]) {
    testWidgets('login response ($role) lands on $expected', (tester) async {
      final dio = Dio();
      final local = AuthLocalSource();
      final requests = <Object?>[];
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requests.add(options.data);
            final response = Response(
              requestOptions: options,
              statusCode: role == null ? 401 : 200,
              data: role == null
                  ? {'message': message}
                  : {
                      'success': true,
                      'data': {
                        'token': 'backend-token',
                        'user': {
                          'id': 'u1',
                          'name': 'Test',
                          'email': 'mitra@gmail.com',
                          'role': role,
                        },
                      },
                    },
            );
            if (role == null) {
              handler.reject(
                DioException(
                  requestOptions: options,
                  response: response,
                  type: DioExceptionType.badResponse,
                ),
              );
            } else {
              handler.resolve(response);
            }
          },
        ),
      );
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(
            AuthRepositoryImpl(
              remoteSource: AuthRemoteSource(dio),
              localSource: local,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      final router = container.read(appRouterProvider);
      router.go(AppRoutePaths.login);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pilih Cepat Akun Demo:'), findsNothing);
      expect(find.text('Log In'), findsOneWidget);
      await tester.enterText(
        find.byType(TextFormField).first,
        'mitra@gmail.com',
      );
      final password = role == null ? 'mitra123' : 'backend-password';
      await tester.enterText(find.byType(TextFormField).at(1), password);
      final submit = find.text('MASUK');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(requests.single, containsPair('password', password));
      expect(router.routeInformationProvider.value.uri.path, expected);
      if (message != null) expect(find.text(message), findsOneWidget);
      expect(await local.getToken(), message == null ? 'backend-token' : null);
    });
  }
}
