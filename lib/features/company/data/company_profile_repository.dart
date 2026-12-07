import 'package:dio/dio.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_mapper.dart';
import '../../auth/data/models/user_model.dart';
import '../../auth/domain/entities/auth_session.dart';
import '../../auth/domain/entities/auth_user.dart';

class CompanyProfileRepository {
  CompanyProfileRepository(this._dio);

  final Dio _dio;

  Future<AuthUser> profile(
    AuthSession session, {
    Map<String, String>? changes,
  }) async {
    try {
      final response = await _dio.request<dynamic>(
        '/api/mitra/profile',
        data: changes,
        options: Options(
          method: changes == null ? 'GET' : 'PATCH',
          headers: {'Authorization': 'Bearer ${session.token}'},
        ),
      );
      final body = response.data as Map<String, dynamic>;
      if (body['success'] != true) {
        throw ServerException(
          message: body['message'] as String? ?? 'Profil tidak dapat dimuat.',
        );
      }
      final json = body['data'] as Map<String, dynamic>;
      final user = UserModel.fromJson(json).toEntity();
      if (json['id'] != session.user.id ||
          !user.isMitra ||
          json['name'] is! String ||
          user.name.trim().isEmpty ||
          json['email'] is! String ||
          user.email.trim().isEmpty) {
        throw const FormatException('Invalid partner profile');
      }
      return user;
    } on DioException catch (error) {
      throw ErrorMapper.fromDioException(error);
    } on TypeError {
      throw const ServerException(
        message: 'Data profil dari server tidak valid.',
      );
    } on FormatException {
      throw const ServerException(
        message: 'Data profil dari server tidak valid.',
      );
    }
  }
}
