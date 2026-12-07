import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_finder/app/router.dart';
import 'package:path_finder/core/network/network_providers.dart';
import 'package:path_finder/features/auth/presentation/providers/authenticated_client.dart';
import 'package:path_finder/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _token = 'synthetic-session';
const _user = {
  'id': 'student-1',
  'name': 'Test Student',
  'email': 'student@example.test',
  'role': 'mahasiswa',
};

void main() {
  for (final scenario in [
    'valid',
    'rejected at restore',
    'expired on dashboard',
  ]) {
    testWidgets('real auth and dashboard providers: $scenario', (tester) async {
      SharedPreferences.setMockInitialValues({
        'auth_token': _token,
        'auth_user': jsonEncode(_user),
      });
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final requests = <(String, bool)>[];
      final fakeServer = InterceptorsWrapper(
        onRequest: (request, handler) {
          final path = request.path;
          final hasBearer =
              request.headers['Authorization'] == 'Bearer $_token';
          requests.add((path, hasBearer));
          final accepted =
              hasBearer &&
              switch (scenario) {
                'rejected at restore' => false,
                'expired on dashboard' => path == '/api/auth/me',
                _ => true,
              };
          if (!accepted) {
            handler.reject(
              DioException.badResponse(
                statusCode: 401,
                requestOptions: request,
                response: Response(
                  requestOptions: request,
                  statusCode: 401,
                  data: {
                    'message': hasBearer
                        ? 'Token invalid'
                        : 'token tidak ditemukan',
                  },
                ),
              ),
              true,
            );
            return;
          }
          handler.resolve(
            Response(
              requestOptions: request,
              data: {
                'success': true,
                'data': path == '/api/auth/me' ? _user : [],
                'paging': {'total_page': 1},
              },
            ),
          );
        },
      );
      container.read(plainDioClientProvider).interceptors.add(fakeServer);
      container.read(dioClientProvider).interceptors.add(fakeServer);
      final router = container.read(appRouterProvider);
      router.go(AppRoutePaths.dashboard);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(requests.first, ('/api/auth/me', true));
      if (scenario == 'valid') {
        expect(
          requests.skip(1),
          unorderedEquals([
            ('/api/jobs', true),
            ('/api/mahasiswa/applications', true),
          ]),
        );
        expect(find.byType(DashboardPage), findsOneWidget);
      } else {
        if (scenario == 'rejected at restore') expect(requests, hasLength(1));
        if (scenario == 'expired on dashboard') {
          expect(requests.skip(1), contains(('/api/jobs', true)));
        }
        expect(find.byType(DashboardPage), findsNothing);
        expect(
          router.routeInformationProvider.value.uri.path,
          AppRoutePaths.login,
        );
        expect(
          (await SharedPreferences.getInstance()).containsKey('auth_token'),
          isFalse,
        );
      }
    });
  }
}
