import 'package:dio/dio.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_mapper.dart';
import '../domain/models/job_vacancy.dart';

typedef StudentJobsPage = ({List<JobVacancy> jobs, int totalPages});

class StudentJobsRepository {
  StudentJobsRepository(this._dio);

  final Dio _dio;

  Future<StudentJobsPage> list({
    required int page,
    required String search,
    required String category,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/jobs',
        queryParameters: {
          'status': 'aktif',
          'page': page,
          'size': 10,
          if (search.trim().isNotEmpty) 'search': search.trim(),
          if (category.isNotEmpty) 'category': category,
        },
      );
      final body = response.data;
      if (body?['success'] != true) {
        throw ServerException(
          message: body?['message'] as String? ?? 'Lowongan gagal dimuat.',
        );
      }
      final paging = body!['paging'] as Map<String, dynamic>;
      return (
        jobs: (body['data'] as List).map((raw) {
          final job = raw as Map<String, dynamic>;
          return JobVacancy(
            title: job['title'] as String,
            company: job['company'] as String,
            location: job['location'] as String,
            type: job['work_type'] as String,
            description: job['description'] as String,
            category: job['category'] as String,
            requirements: List<String>.from(
              job['required_skills'] as List? ?? [],
            ),
            optionalSkills: List<String>.from(
              job['optional_skills'] as List? ?? [],
            ),
          );
        }).toList(),
        totalPages: paging['total_page'] as int,
      );
    } on DioException catch (error) {
      throw ErrorMapper.fromDioException(error);
    } on TypeError {
      throw const ServerException(message: 'Data lowongan tidak valid.');
    }
  }
}
