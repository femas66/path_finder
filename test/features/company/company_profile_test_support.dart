import 'package:dio/dio.dart';

const profileJson = <String, dynamic>{
  'id': '1',
  'role': 'mitra',
  'name': 'PT Profil Server',
  'email': 'test@example.com',
  'location': 'Bandung',
  'address': 'Jalan Utama 42',
  'industry': 'Teknologi',
  'description': 'Pengembangan produk.',
  'phone': '+62 811000000',
  'website': 'https://example.com',
  'profile_picture': 'https://example.com/foto.png',
  'is_profile_completed': true,
};

Dio profileDio({
  Future<Map<String, dynamic>> Function(RequestOptions)? respond,
}) => Dio()
  ..interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        try {
          final data = respond == null ? profileJson : await respond(options);
          handler.resolve(
            Response(
              requestOptions: options,
              data: {'success': true, 'data': data},
            ),
          );
        } on DioException catch (error) {
          handler.reject(error);
        }
      },
    ),
  );

DioException profileFailure(
  RequestOptions options,
  int status,
  String message,
) => DioException.badResponse(
  statusCode: status,
  requestOptions: options,
  response: Response(
    requestOptions: options,
    statusCode: status,
    data: {'message': message},
  ),
);
