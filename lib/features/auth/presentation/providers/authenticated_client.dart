import 'dart:async';

import 'package:dio/dio.dart';
import 'package:path_finder/core/network/dio_client.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'auth_controller.dart';

part 'authenticated_client.g.dart';

@Riverpod(keepAlive: true)
Dio dioClient(Ref ref) {
  final dio = createDioClient(
    getToken: () async => ref.read(authControllerProvider).asData?.value?.token,
  );
  dio.interceptors.add(
    InterceptorsWrapper(
      onError: (error, handler) {
        if (ref.mounted && error.response?.statusCode == 401) {
          final session = ref.read(authControllerProvider).asData?.value;
          // A delayed 401 for a different token must not log out this session.
          if (session != null &&
              error.requestOptions.headers['Authorization'] ==
                  'Bearer ${session.token}') {
            unawaited(ref.read(authControllerProvider.notifier).logout());
          }
        }
        handler.next(error);
      },
    ),
  );
  ref.onDispose(dio.close);
  return dio;
}
