import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_finder/app/app.dart';
import 'package:path_finder/app/router.dart';
import 'package:path_finder/core/errors/app_exception.dart';
import 'package:path_finder/core/network/network_providers.dart';
import 'package:path_finder/features/auth/presentation/providers/auth_controller.dart';
import 'package:path_finder/features/auth/presentation/providers/authenticated_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _token = 'fixture-bearer';
const _mitra = {
  'id': 'mitra-1',
  'name': 'Perusahaan Contoh',
  'role': 'mitra',
  'email': 'mitra@example.test',
  'is_profile_completed': false,
};
const _profile = {
  'name': 'Perusahaan Contoh',
  'industry': 'Teknologi',
  'address': 'Jalan Contoh 12',
};

void main() {
  testWidgets(
    'verifies, claims, gates dashboard, and completes Go onboarding',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final requests = <RequestOptions>[];
      final fake = InterceptorsWrapper(
        onRequest: (options, handler) {
          requests.add(options);
          final data = switch (options.path) {
            '/api/mitra/invitations/verify' => {
              'valid': true,
              'code': '012345',
            },
            '/api/mitra/invitations/claim' => {
              'token': _token,
              'user': _mitra,
              'next_step': 'onboarding_profile',
            },
            '/api/mitra/profile/onboarding' => {
              ..._mitra,
              ..._profile,
              'is_profile_completed': true,
            },
            _ => [],
          };
          handler.resolve(
            Response(
              requestOptions: options,
              data: {
                'success': true,
                'data': data,
                'paging': {'total_page': 1},
              },
            ),
          );
        },
      );
      container.read(plainDioClientProvider).interceptors.add(fake);
      container.read(dioClientProvider).interceptors.add(fake);
      final router = container.read(appRouterProvider);
      await tester.pumpWidget(
        UncontrolledProviderScope(container: container, child: const App()),
      );
      await tester.pumpAndSettle();
      router.go(AppRoutePaths.mitraProfileOnboarding);
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        AppRoutePaths.login,
      );
      final invite = find.text('Punya undangan mitra?');
      await tester.ensureVisible(invite);
      await tester.tap(invite);
      await tester.pumpAndSettle();
      final verify = find.text('Verifikasi Kode');
      await tester.tap(verify);
      await tester.pumpAndSettle();
      expect(requests, isEmpty);
      await tester.enterText(find.byKey(const Key('mitra_code')), '012345');
      await tester.tap(verify);
      await tester.pumpAndSettle();
      expect(requests.single.data, {'code': '012345'});
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), _mitra['email']! as String);
      await tester.enterText(fields.at(1), 'fixture-password');
      await tester.enterText(fields.at(2), 'fixture-password');
      final claim = find.text('Buat Akun Mitra');
      await tester.ensureVisible(claim);
      await tester.tap(claim);
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        AppRoutePaths.mitraProfileOnboarding,
      );
      expect(
        requests.map((r) => (r.method, r.path, r.headers['Authorization'])),
        [
          ('POST', '/api/mitra/invitations/verify', null),
          ('POST', '/api/mitra/invitations/claim', null),
        ],
      );
      expect(requests.last.data, {
        'code': '012345',
        'email': _mitra['email'],
        'password': 'fixture-password',
        'confirm_password': 'fixture-password',
      });
      router.go(AppRoutePaths.companyDashboard);
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        AppRoutePaths.mitraProfileOnboarding,
      );
      expect(requests, hasLength(2));
      await tester.enterText(
        find.byKey(const ValueKey('mitra_profile_industry')),
        _profile['industry']!,
      );
      await tester.enterText(
        find.byKey(const ValueKey('mitra_profile_address')),
        _profile['address']!,
      );
      final save = find.text('Simpan Profil');
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      final request = requests[2];
      expect(
        (request.method, request.path, request.headers['Authorization']),
        ('PUT', '/api/mitra/profile/onboarding', 'Bearer $_token'),
      );
      expect(request.data, _profile);
      expect(
        router.routeInformationProvider.value.uri.path,
        AppRoutePaths.companyDashboard,
      );
    },
  );

  test('claim response with wrong role never persists credentials', () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container
        .read(plainDioClientProvider)
        .interceptors
        .add(
          InterceptorsWrapper(
            onRequest: (request, handler) => handler.resolve(
              Response(
                requestOptions: request,
                data: {
                  'success': true,
                  'data': {
                    'token': _token,
                    'user': {..._mitra, 'role': 'admin'},
                    'next_step': 'onboarding_profile',
                  },
                },
              ),
            ),
          ),
        );
    await container.read(authControllerProvider.future);
    await expectLater(
      container
          .read(authControllerProvider.notifier)
          .claimMitraInvitation(
            code: '012345',
            email: _mitra['email']! as String,
            password: 'fixture-password',
            confirmPassword: 'fixture-password',
          ),
      throwsA(isA<AppException>()),
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('auth_token'), isNull);
    expect(prefs.getString('auth_user'), isNull);
  });

  testWidgets(
    'restored mitra with incomplete profile cannot enter student routes',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'auth_token': _token,
        'auth_user': jsonEncode(_mitra),
      });
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final requests = <(String, Object?)>[];
      container
          .read(plainDioClientProvider)
          .interceptors
          .add(
            InterceptorsWrapper(
              onRequest: (request, handler) {
                requests.add((request.path, request.headers['Authorization']));
                handler.resolve(
                  Response(
                    requestOptions: request,
                    data: {'success': true, 'data': _mitra},
                  ),
                );
              },
            ),
          );
      final router = container.read(appRouterProvider);
      router.go(AppRoutePaths.dashboard);
      await tester.pumpWidget(
        UncontrolledProviderScope(container: container, child: const App()),
      );
      await tester.pumpAndSettle();
      expect(requests, [('/api/auth/me', 'Bearer $_token')]);
      expect(
        router.routeInformationProvider.value.uri.path,
        AppRoutePaths.mitraProfileOnboarding,
      );
    },
  );
}
