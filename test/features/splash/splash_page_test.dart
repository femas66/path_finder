import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_finder/app/router.dart';
import 'package:path_finder/features/auth/domain/entities/auth_session.dart';
import 'package:path_finder/features/auth/domain/entities/auth_user.dart';
import 'package:path_finder/features/auth/presentation/providers/auth_controller.dart';
import 'package:path_finder/features/company/presentation/pages/company_dashboard_page.dart';
import 'package:path_finder/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:path_finder/features/story/presentation/pages/story_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RestoringAuth extends AuthController {
  final restored = Completer<AuthSession?>();

  @override
  Future<AuthSession?> build() => restored.future;

  @override
  Future<void> logout() async => state = const AsyncData(null);
}

AuthSession _session(String role) => AuthSession(
  token: 'test-session',
  user: AuthUser(id: '1', name: 'Test', email: 'test@example.com', role: role),
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final (role, link, expected) in [
    (null, AppRoutePaths.companyNotifications, AppRoutePaths.login),
    (null, '/company-dashboard/notifications/', AppRoutePaths.login),
    ('admin', AppRoutePaths.story, AppRoutePaths.login),
    ('mahasiswa', AppRoutePaths.companyNotifications, AppRoutePaths.dashboard),
    ('mahasiswa', AppRoutePaths.jobDetail, AppRoutePaths.dashboard),
    (null, AppRoutePaths.job('test-id'), AppRoutePaths.login),
    (
      'mitra',
      AppRoutePaths.studentNotifications,
      AppRoutePaths.companyDashboard,
    ),
    (null, AppRoutePaths.studentProfile, AppRoutePaths.login),
    (
      'mitra',
      AppRoutePaths.recommendationProcessing,
      AppRoutePaths.companyDashboard,
    ),
    ('mahasiswa', AppRoutePaths.splash, AppRoutePaths.dashboard),
    ('mitra', AppRoutePaths.splash, AppRoutePaths.companyDashboard),
    (null, AppRoutePaths.splash, AppRoutePaths.onboarding),
  ]) {
    testWidgets('$link waits for restore, then $role lands on $expected', (
      tester,
    ) async {
      final auth = _RestoringAuth();
      final container = ProviderContainer(
        overrides: [authControllerProvider.overrideWith(() => auth)],
      );
      addTearDown(container.dispose);
      final router = container.read(appRouterProvider);
      router.go(link);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pump();
      expect(find.byType(DashboardPage), findsNothing);
      expect(find.byType(CompanyDashboardPage), findsNothing);
      expect(find.byType(StoryPage), findsNothing);
      expect(find.text('Log In'), findsNothing);

      auth.restored.complete(role == null ? null : _session(role));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, expected);

      if (expected == AppRoutePaths.dashboard ||
          expected == AppRoutePaths.companyDashboard) {
        await auth.logout();
        await tester.pumpAndSettle();
        expect(
          router.routeInformationProvider.value.uri.path,
          AppRoutePaths.login,
        );
      }
    });
  }
}
