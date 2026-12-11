import 'package:dio/dio.dart';

/// Remote source untuk mendaftarkan dan melepas token FCM perangkat pada backend.
class FcmRemoteSource {
  FcmRemoteSource(this._dio);

  final Dio _dio;

  static const String fcmTokenPath = '/api/users/fcm-token';

  Future<void> registerToken({
    required String accessToken,
    required String fcmToken,
  }) async {
    await _dio.patch<void>(
      fcmTokenPath,
      data: {'fcm_token': fcmToken},
      options: Options(headers: {'Authorization': 'Bearer $accessToken'}),
    );
  }

  Future<void> deleteToken({required String accessToken}) async {
    await _dio.delete<void>(
      fcmTokenPath,
      options: Options(headers: {'Authorization': 'Bearer $accessToken'}),
    );
  }
}
