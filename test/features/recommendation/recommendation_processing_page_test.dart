import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:path_finder/features/recommendation/domain/entities/recommendation.dart';
import 'package:path_finder/features/recommendation/domain/recommendation_repository.dart';
import 'package:path_finder/features/recommendation/presentation/pages/recommendation_processing_page.dart';
import 'package:path_finder/features/recommendation/presentation/providers/recommendation_providers.dart';

import 'package:path_finder/app/router.dart';
import 'package:path_finder/core/errors/app_exception.dart';
import 'package:path_finder/features/auth/domain/entities/auth_session.dart';
import 'package:path_finder/features/auth/domain/entities/auth_user.dart';
import 'package:path_finder/features/auth/presentation/providers/auth_controller.dart';
import 'package:path_finder/features/dashboard/presentation/pages/student_notifications_page.dart';
import 'package:path_finder/features/recommendation/presentation/providers/recommendation_controller.dart';

class _Auth extends AuthController {
  @override
  AuthSession build() => _session('user-1');

  void switchAccount() => state = AsyncData(_session('user-2'));

  AuthSession _session(String id) => AuthSession(
    token: id,
    user: AuthUser(id: id, name: '', email: '', role: 'mahasiswa'),
  );
}

class _Repository implements RecommendationRepository {
  final requests = <Completer<Recommendation>>[];

  @override
  Future<Recommendation> generate({required DateTime consentAt}) {
    final request = Completer<Recommendation>();
    requests.add(request);
    return request.future;
  }
}

const _result = Recommendation(
  id: 'rec-1',
  studentId: 'user-1',
  storyId: 'story-1',
  generatedAt: null,
);

void main() {
  late _Repository repository;
  late ProviderContainer container;
  final consent = DateTime.utc(2026);

  Future<void> open(WidgetTester tester, {double scale = 1}) async {
    repository = _Repository();
    container = ProviderContainer.test(
      overrides: [
        authControllerProvider.overrideWith(_Auth.new),
        recommendationRepositoryProvider.overrideWithValue(repository),
      ],
    );
    final router = GoRouter(
      initialLocation: AppRoutePaths.recommendationProcessing,
      routes: [
        GoRoute(
          path: AppRoutePaths.story,
          builder: (_, _) => const Scaffold(body: Text('Formulir cerita')),
        ),
        GoRoute(
          path: AppRoutePaths.recommendationProcessing,
          builder: (_, _) => RecommendationProcessingPage(consentAt: consent),
        ),
        GoRoute(
          path: AppRoutePaths.dashboard,
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => context.push(AppRoutePaths.studentNotifications),
              child: const Text('Buka notifikasi'),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutePaths.studentNotifications,
          builder: (_, _) => const StudentNotificationsPage(),
        ),
        GoRoute(
          path: AppRoutePaths.recommendation,
          builder: (_, _) => const Scaffold(body: Text('Halaman hasil')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> inbox(WidgetTester tester) async {
    await tester.tap(find.text('Buka notifikasi'));
    await tester.pumpAndSettle();
  }

  testWidgets('rejection offers retry, edit and home at 320px and 200%', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 480));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await open(tester, scale: 2);

    void reject() => repository.requests.last.completeError(
      const ValidationException(
        message: 'Invalid recommendation request',
        statusCode: 400,
      ),
    );

    reject();
    await tester.pumpAndSettle();
    expect(find.text('Permintaan analisis ditolak'), findsOneWidget);
    expect(find.text('Invalid recommendation request'), findsNothing);
    expect(tester.takeException(), isNull);

    final retry = find.text('Coba lagi');
    await tester.ensureVisible(retry);
    await tester.tap(retry);
    await tester.pump();
    expect(repository.requests, hasLength(2));
    reject();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Kembali ke Beranda'));
    expect(tester.takeException(), isNull);
    final edit = find.text('Ubah cerita');
    await tester.ensureVisible(edit);
    await tester.tap(edit);
    await tester.pumpAndSettle();
    expect(find.text('Formulir cerita'), findsOneWidget);
    expect(repository.requests, hasLength(2));
  });

  testWidgets(
    'leave retains one request; completion opens results from inbox',
    (tester) async {
      await open(tester);
      await tester.ensureVisible(find.text('Kembali ke Beranda'));
      await tester.tap(find.text('Kembali ke Beranda'));
      await tester.pumpAndSettle();
      await inbox(tester);
      expect(find.text('Analisis sedang berjalan'), findsOneWidget);
      expect(find.text('Analisis selesai'), findsNothing);
      expect(
        await container
            .read(recommendationControllerProvider.notifier)
            .generate(consentAt: consent),
        isNull,
      );
      repository.requests.single.complete(_result);
      await tester.pumpAndSettle();
      expect(find.text('Analisis selesai'), findsOneWidget);
      await tester.tap(find.text('Analisis selesai'));
      await tester.pumpAndSettle();
      expect(find.text('Halaman hasil'), findsOneWidget);
    },
  );

  testWidgets('system back leaves; failure remains actionable in inbox', (
    tester,
  ) async {
    await open(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    repository.requests.single.completeError(
      const ServerException(message: 'Gagal'),
    );
    await tester.pumpAndSettle();
    await inbox(tester);
    expect(find.text('Analisis gagal'), findsOneWidget);
    await tester.tap(find.text('Analisis gagal'));
    await tester.pumpAndSettle();
    expect(find.text('Halaman hasil'), findsOneWidget);
    final retry = container
        .read(recommendationControllerProvider.notifier)
        .generate(consentAt: consent);
    repository.requests.last.complete(_result);
    expect(await retry, _result);
  });

  testWidgets('staying on processing opens results automatically', (
    tester,
  ) async {
    await open(tester);
    repository.requests.single.complete(_result);
    await tester.pumpAndSettle();
    expect(find.text('Halaman hasil'), findsOneWidget);
  });

  testWidgets('account switch discards late completion', (tester) async {
    await open(tester);
    await tester.ensureVisible(find.text('Kembali ke Beranda'));
    await tester.tap(find.text('Kembali ke Beranda'));
    await tester.pumpAndSettle();
    (container.read(authControllerProvider.notifier) as _Auth).switchAccount();
    repository.requests.single.complete(_result);
    await tester.pumpAndSettle();
    await inbox(tester);
    expect(find.text('Belum ada analisis pada sesi ini.'), findsOneWidget);
  });
}
