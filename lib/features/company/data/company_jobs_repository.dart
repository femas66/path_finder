import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_mapper.dart';
import '../domain/company_jobs_repository.dart';
import '../domain/models/company_job.dart';

class DioCompanyJobsRepository implements CompanyJobsRepository {
  DioCompanyJobsRepository(this.dio);
  final Dio dio;

  static const _path = '/api/mitra/jobs';

  Future<Map<String, dynamic>> _request(
    String method, {
    String? id,
    String? token,
    Map<String, dynamic>? data,
    Map<String, dynamic>? query,
  }) async {
    try {
      final response = await dio.request<Map<String, dynamic>>(
        id == null ? _path : '$_path/${Uri.encodeComponent(id)}',
        data: data,
        queryParameters: query,
        options: Options(
          method: method,
          headers: token == null ? null : {'Authorization': 'Bearer $token'},
        ),
      );
      final body = response.data;
      if (body == null || body['success'] != true) {
        throw ServerException(
          message:
              body?['message'] as String? ??
              'Permintaan gagal. Muat ulang daftar.',
        );
      }
      return body;
    } catch (error, stack) {
      throw ErrorMapper.fromObject(error, stack);
    }
  }

  CompanyJob _job(dynamic raw) {
    final json = raw as Map;
    return CompanyJob(
      id: json['id'] as String,
      title: json['title'] as String,
      category: json['category'] as String,
      // Go stores html.EscapeString output. Decode exactly one layer for editing.
      description: (json['description'] as String).replaceAllMapped(
        RegExp(r'&(?:amp|lt|gt|#34|#39);'),
        (match) => const {
          '&amp;': '&',
          '&lt;': '<',
          '&gt;': '>',
          '&#34;': '"',
          '&#39;': "'",
        }[match[0]]!,
      ),
      location: json['location'] as String,
      workType: json['work_type'] as String,
      requiredSkills: List<String>.from(json['required_skills'] as List? ?? []),
      optionalSkills: List<String>.from(json['optional_skills'] as List? ?? []),
      company: json['company'] as String,
      status: json['status'] as String,
      sourceUrl: json['source_url'] as String? ?? '',
    );
  }

  @override
  Future<CompanyJobsPage> list({
    int page = 1,
    int size = 10,
    bool closed = false,
  }) async {
    try {
      final body = await _request(
        'GET',
        query: {
          'page': page,
          'size': size,
          'status': closed ? 'ditutup' : 'aktif',
        },
      );
      final paging = body['paging'] as Map;
      return CompanyJobsPage(
        (body['data'] as List).map(_job).toList(),
        (paging['page'] as num).toInt(),
        page < (paging['total_page'] as num).toInt(),
        (paging['total_item'] as num).toInt(),
      );
    } catch (error, stack) {
      throw ErrorMapper.fromObject(error, stack);
    }
  }

  @override
  Future<void> setClosed(
    String id, {
    required bool closed,
    required String token,
  }) async {
    final status = closed ? 'ditutup' : 'aktif';
    final body = await _request(
      'PATCH',
      id: id,
      token: token,
      data: {'status': status},
    );
    final data = body['data'];
    if (data is! Map || data['id'] != id || data['status'] != status) {
      throw const ServerException(
        message: 'Status lowongan belum terkonfirmasi. Muat ulang daftar.',
      );
    }
  }

  Map<String, dynamic> _fields(CreateCompanyJob input) => {
    'title': input.title,
    'category': input.category,
    'description': input.description,
    'location': input.location,
    'work_type': input.workType,
    'required_skills': input.requiredSkills,
    'optional_skills': input.optionalSkills,
    'source_url': input.sourceUrl,
  };

  @override
  Future<CompanyJob> update(
    CompanyJob original,
    CreateCompanyJob input, {
    required String token,
  }) async {
    input.validate();
    final data = _fields(input);
    final before = {
      'title': original.title,
      'category': original.category,
      'description': original.description,
      'location': original.location,
      'work_type': original.workType,
      'required_skills': original.requiredSkills,
      'optional_skills': original.optionalSkills,
      'source_url': original.sourceUrl,
    };
    data.removeWhere(
      (key, value) => value is List<String>
          ? listEquals(value, before[key] as List<String>)
          : value == before[key],
    );
    if (data.isEmpty) return original;
    final body = await _request(
      'PATCH',
      id: original.id,
      token: token,
      data: data,
    );
    try {
      final raw = body['data'];
      if (raw is Map && raw['id'] == original.id) return _job(raw);
    } on TypeError {
      // Treat malformed success payloads as unconfirmed writes.
    }
    throw const ServerException(
      message: 'Perubahan lowongan belum terkonfirmasi. Muat ulang daftar.',
    );
  }

  @override
  Future<void> delete(String id, {required String token}) async {
    await _request('DELETE', id: id, token: token);
  }

  @override
  Future<CompanyJob> create(CreateCompanyJob input) async {
    input.validate();
    try {
      final body = await _request(
        'POST',
        data: {..._fields(input), 'status': 'aktif'},
      );
      return _job(body['data']);
    } catch (error, stack) {
      throw ErrorMapper.fromObject(error, stack);
    }
  }
}
