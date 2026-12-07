import 'package:dio/dio.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_mapper.dart';
import '../domain/models/job_vacancy.dart';

typedef StudentProfile = ({
  String name,
  String email,
  String nim,
  String location,
  String picture,
  String cv,
  String portfolio,
});

typedef StudentApplication = ({
  String jobId,
  String title,
  String company,
  String status,
  DateTime createdAt,
});

class StudentRepository {
  StudentRepository(this._dio);

  final Dio _dio;
  static const _profilePath = '/api/mahasiswa/profile';
  static String _jobPath(String id) => '/api/jobs/${Uri.encodeComponent(id)}';

  Future<JobVacancy> job(String id) =>
      _request(() => _dio.get(_jobPath(id)), (data) {
        final job = JobVacancy.fromJson(data as Map<String, dynamic>);
        if (job.id != id) throw const FormatException('Job ID mismatch');
        return job;
      });

  Future<List<StudentApplication>> applications() => _request(
    () => _dio.get('/api/mahasiswa/applications'),
    (data) => (data as List? ?? const []).map(_application).toList(),
  );

  Future<StudentApplication> apply(String id) =>
      _request(() => _dio.post('${_jobPath(id)}/apply'), _application);

  Future<StudentProfile> profile() =>
      _request(() => _dio.get(_profilePath), _profile);

  Future<StudentProfile> updateProfile(Map<String, String> changes) =>
      _request(() => _dio.patch(_profilePath, data: changes), _profile);

  static StudentApplication _application(dynamic data) {
    // Go emits flat fields; OpenAPI documents an optional nested job.
    final job = data['job'] as Map<String, dynamic>?;
    return (
      jobId: data['job_id'] as String,
      title:
          data['job_title'] as String? ??
          job?['title'] as String? ??
          'Lowongan',
      company: data['company'] as String? ?? job?['company'] as String? ?? '',
      status: data['status'] as String,
      createdAt: DateTime.parse(data['created_at'] as String),
    );
  }

  static StudentProfile _profile(dynamic data) => (
    name: data['name'] as String,
    email: data['email'] as String,
    nim: data['nim'] as String? ?? '',
    location: data['location'] as String? ?? '',
    picture: data['profile_picture'] as String? ?? '',
    cv: data['cv'] as String? ?? '',
    portfolio: data['portfolio_url'] as String? ?? '',
  );

  Future<T> _request<T>(
    Future<Response<dynamic>> Function() send,
    T Function(dynamic data) decode,
  ) async {
    try {
      final response = await send();
      final body = response.data as Map<String, dynamic>;
      if (body['success'] != true) {
        throw ServerException(
          message: body['message'] as String? ?? 'Permintaan gagal.',
        );
      }
      if (!body.containsKey('data')) {
        throw const FormatException('Missing data');
      }
      return decode(body['data']);
    } on DioException catch (error) {
      throw ErrorMapper.fromDioException(error);
    } on TypeError {
      throw const ServerException(message: 'Data dari server tidak valid.');
    } on FormatException {
      throw const ServerException(message: 'Data dari server tidak valid.');
    }
  }
}
