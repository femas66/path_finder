import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/router.dart';
import '../../features/auth/domain/entities/auth_session.dart';
import '../../features/auth/presentation/providers/auth_controller.dart';
import '../network/network_providers.dart';
import '../../features/dashboard/presentation/providers/student_provider.dart';
import 'fcm_remote_source.dart';
import 'fcm_service.dart';
import 'notification_payload.dart';
import 'notification_providers.dart';

final rootScaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

final fcmRemoteSourceProvider = Provider<FcmRemoteSource>((ref) {
  return FcmRemoteSource(ref.watch(plainDioClientProvider));
});

final fcmLifecycleProvider = Provider<FcmLifecycleCoordinator>((ref) {
  final coordinator = FcmLifecycleCoordinator(ref);
  ref.listen<AsyncValue<AuthSession?>>(
    authControllerProvider,
    (previous, next) {
      coordinator.handleAuthState(next.asData?.value);
    },
    fireImmediately: true,
  );
  ref.onDispose(coordinator.dispose);
  return coordinator;
});

/// Mengoordinasikan siklus hidup FCM (registrasi token, foreground banner, dan navigasi tap)
/// berdasarkan status autentikasi mahasiswa.
class FcmLifecycleCoordinator {
  FcmLifecycleCoordinator(this._ref);

  final Ref _ref;

  StreamSubscription<NotificationPayload>? _foregroundSub;
  StreamSubscription<NotificationPayload>? _openedAppSub;
  StreamSubscription<String>? _tokenRefreshSub;

  AuthSession? _activeSession;
  String? _lastRegisteredKey;
  bool _listenersAttached = false;

  void handleAuthState(AuthSession? session) {
    if (session == null || !session.user.isMahasiswa) {
      _activeSession = null;
      _lastRegisteredKey = null;
      return;
    }

    _activeSession = session;
    unawaited(_syncSession(session));
  }

  Future<void> _syncSession(AuthSession session) async {
    final fcmService = _ref.read(fcmServiceProvider);
    _attachListeners(fcmService);

    final initialized = await fcmService.initialize(
      onNotificationTapped: handleNotificationTap,
    );
    if (!initialized) return;

    final token = await fcmService.getToken();
    if (token == null || token.trim().isEmpty) return;

    await _registerTokenIfNeeded(session, token.trim());
  }

  void _attachListeners(FcmService fcmService) {
    if (_listenersAttached) return;
    _listenersAttached = true;

    _foregroundSub = fcmService.onForegroundMessage.listen(
      handleForegroundMessage,
    );
    _openedAppSub = fcmService.onMessageOpenedApp.listen(
      handleNotificationTap,
    );
    _tokenRefreshSub = fcmService.onTokenRefresh.listen((newToken) {
      final session = _activeSession;
      final trimmed = newToken.trim();
      if (session != null && trimmed.isNotEmpty) {
        unawaited(_registerTokenIfNeeded(session, trimmed));
      }
    });
  }

  Future<void> _registerTokenIfNeeded(
    AuthSession session,
    String fcmToken,
  ) async {
    final key = '${session.user.id}:$fcmToken';
    if (_lastRegisteredKey == key) return;

    try {
      await _ref
          .read(fcmRemoteSourceProvider)
          .registerToken(accessToken: session.token, fcmToken: fcmToken);
      _lastRegisteredKey = key;
    } catch (e) {
      debugPrint('FCM token sync error: $e');
    }
  }

  void handleForegroundMessage(NotificationPayload payload) {
    _ref.invalidate(studentApplicationsProvider);

    final messenger = rootScaffoldMessengerKey.currentState;
    if (messenger == null) return;

    final title = payload.title?.trim();
    final body = payload.body?.trim();
    final message = [
      if (title != null && title.isNotEmpty) title,
      if (body != null && body.isNotEmpty) body,
    ].join(' — ');

    if (message.isEmpty) return;

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            label: 'Lihat',
            onPressed: () => handleNotificationTap(payload),
          ),
        ),
      );
  }

  void handleNotificationTap(NotificationPayload payload) {
    final session = _activeSession;
    if (session == null || !session.user.isMahasiswa) return;

    _ref.invalidate(studentApplicationsProvider);

    final jobId = payload.data['job_id']?.toString().trim() ?? '';
    final target = jobId.isNotEmpty
        ? AppRoutePaths.job(jobId)
        : AppRoutePaths.dashboard;
    _ref.read(appRouterProvider).go(target);
  }

  void dispose() {
    unawaited(_foregroundSub?.cancel());
    unawaited(_openedAppSub?.cancel());
    unawaited(_tokenRefreshSub?.cancel());
  }
}
