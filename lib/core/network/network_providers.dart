import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'dio_client.dart';

part 'network_providers.g.dart';

@Riverpod(keepAlive: true)
Dio plainDioClient(Ref ref) {
  final dio = createDioClient();
  ref.onDispose(dio.close);
  return dio;
}
