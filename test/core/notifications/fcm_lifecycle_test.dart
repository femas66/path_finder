import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:path_finder/app/router.dart';
import 'package:path_finder/core/notifications/fcm_lifecycle.dart';
import 'package:path_finder/core/notifications/fcm_remote_source.dart';
import 'package:path_finder/core/notifications/fcm_service.dart';
import 'package:path_finder/core/notifications/notification_payload.dart';
import 'package:path_finder/core/notifications/notification_providers.dart';
import 'package:path_finder/features/auth/domain/entities/auth_session.dart';
import 'package:path_finder/features/auth/domain/entities/auth_user.dart';
import 'package:path_finder/features/auth/presentation/providers/auth_controller.dart';

class _FakeFcmService extends FcmService {
  final _fgController = StreamController<NotificationPayload>.broadcast();
  final _openController = StreamController<NotificationPayload>.broadcast();
  final _refreshController = StreamController<String>.broadcast();

  String? tokenToReturn = 'device-fcm-token-12345';
  bool initResult = true;
  int initializeCalls = 0;

  @override
  Stream<NotificationPayload> get onForegroundMessage => _fgController.stream;

  @override
  Stream<NotificationPayload> get onMessageOpenedApp => _openController.stream;

  @override
  Stream<String> get onTokenRefresh => _refreshController.stream;

  @override
  Future<bool> initialize({
    void Function(NotificationPayload payload)? onNotificationTapped,
  }) async {
    initializeCalls++;
    return initResult;
  }

  @override
  Future<String?> getToken() async => tokenToReturn;

  @override
  Future<void> deleteToken() async {}

  void emitForeground(NotificationPayload payload) {
    _fgController.add(payload);
  }

  void emitOpenedApp(NotificationPayload payload) {
    _openController.add(payload);
  }
}

class _TestAuthController extends AuthController {
  _TestAuthController(this._session);

  final AuthSession? _session;

  @override
  FutureOr<AuthSession?> build() => _session;
}

void main() {
  test(
    'FcmLifecycleCoordinator registers token for mahasiswa and skips mitra',
    () async {
      final recordedRequests = <RequestOptions>[];
      final dio = Dio()
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              recordedRequests.add(options);
              handler.resolve(Response(requestOptions: options, statusCode: 200));
            },
          ),
        );

      final fakeFcm = _FakeFcmService();
      const studentSession = AuthSession(
        token: 'jwt-student',
        user: AuthUser(
          id: 'mhs-1',
          name: 'Ayu',
          email: 'ayu@test.id',
          role: 'mahasiswa',
        ),
      );

      final container = ProviderContainer(
        overrides: [
          fcmServiceProvider.overrideWithValue(fakeFcm),
          fcmRemoteSourceProvider.overrideWithValue(FcmRemoteSource(dio)),
          authControllerProvider.overrideWith(
            () => _TestAuthController(studentSession),
          ),
        ],
      );
      addTearDown(container.dispose);

      container.read(fcmLifecycleProvider);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(fakeFcm.initializeCalls, 1);
      expect(recordedRequests.length, 1);
      expect(recordedRequests.first.method, 'PATCH');
      expect(recordedRequests.first.path, '/api/users/fcm-token');
      expect(recordedRequests.first.data, {
        'fcm_token': 'device-fcm-token-12345',
      });
      expect(
        recordedRequests.first.headers['Authorization'],
        'Bearer jwt-student',
      );
    },
  );

  testWidgets('FcmLifecycleCoordinator shows foreground banner and navigates on tap', (
    tester,
  ) async {
    final fakeFcm = _FakeFcmService();
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) =>
              handler.resolve(Response(requestOptions: options, statusCode: 200)),
        ),
      );

    const studentSession = AuthSession(
      token: 'jwt-student',
      user: AuthUser(
        id: 'mhs-1',
        name: 'Ayu',
        email: 'ayu@test.id',
        role: 'mahasiswa',
      ),
    );

    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (_, _) => const Scaffold(body: Text('Home')),
        ),
        GoRoute(
          path: '${AppRoutePaths.jobDetail}/:id',
          builder: (_, state) =>
              Scaffold(body: Text('Job ${state.pathParameters['id']}')),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          fcmServiceProvider.overrideWithValue(fakeFcm),
          fcmRemoteSourceProvider.overrideWithValue(FcmRemoteSource(dio)),
          authControllerProvider.overrideWith(
            () => _TestAuthController(studentSession),
          ),
          appRouterProvider.overrideWithValue(router),
        ],
        child: Consumer(
          builder: (context, ref, _) {
            ref.watch(fcmLifecycleProvider);
            return MaterialApp.router(
              scaffoldMessengerKey: rootScaffoldMessengerKey,
              routerConfig: router,
            );
          },
        ),
      ),
    );

    await tester.pumpAndSettle();

    fakeFcm.emitForeground(
      const NotificationPayload(
        id: '1',
        title: 'Selamat! Lamaran Magang Diterima',
        body: 'Lamaran Anda untuk posisi Backend Intern telah diterima.',
        data: {'type': 'APPLICATION_ACCEPTED', 'job_id': 'job-99'},
      ),
    );
    await tester.pump();
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Selamat! Lamaran Magang Diterima'),
      findsOneWidget,
    );

    await tester.tap(find.text('Lihat'));
    await tester.pumpAndSettle();

    expect(find.text('Job job-99'), findsOneWidget);
  });
}
