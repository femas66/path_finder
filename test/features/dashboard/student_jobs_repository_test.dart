import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_finder/core/errors/app_exception.dart';
import 'package:path_finder/core/network/dio_client.dart';
import 'package:path_finder/features/dashboard/data/student_jobs_repository.dart';

void main() {
  late Dio dio;
  late StudentJobsRepository repository;

  setUp(() {
    dio = createDioClient(getToken: () async => 'test-token');
    dio.interceptors.removeWhere(
      (interceptor) => interceptor is LogInterceptor,
    );
    repository = StudentJobsRepository(dio);
  });
  tearDown(() => dio.close(force: true));

  test(
    'sends authenticated filters and decodes paging and detail fields',
    () async {
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            expect(request.method, 'GET');
            expect(request.path, '/api/jobs');
            expect(request.headers['Authorization'], 'Bearer test-token');
            expect(request.queryParameters, {
              'status': 'aktif',
              'page': 2,
              'size': 10,
              'search': 'Flutter',
              'category': 'Mobile Developer Intern',
            });
            handler.resolve(
              Response(
                requestOptions: request,
                data: {
                  'success': true,
                  'paging': {'page': 2, 'total_page': 3},
                  'data': [
                    {
                      'id': 'job-1',
                      'status': 'aktif',
                      'mitra_id': 'mitra-1',
                      'title': 'Flutter Intern',
                      'company': 'PT Contoh',
                      'location': 'Bandung',
                      'work_type': 'Hybrid',
                      'category': 'Mobile Developer Intern',
                      'description': 'Membangun aplikasi Flutter.',
                      'required_skills': ['Dart'],
                      'optional_skills': null,
                    },
                  ],
                },
              ),
            );
          },
        ),
      );
      final page = await repository.list(
        page: 2,
        search: ' Flutter ',
        category: 'Mobile Developer Intern',
      );
      expect(page.totalPages, 3);
      final job = page.jobs.single;
      expect(job.description, 'Membangun aplikasi Flutter.');
      expect(job.requirements, ['Dart']);
      expect(job.optionalSkills, isEmpty);
      expect(job.type, 'Hybrid');
    },
  );

  test(
    'surfaces API failure instead of returning mock or empty jobs',
    () async {
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            expect(request.queryParameters, {
              'status': 'aktif',
              'page': 1,
              'size': 10,
            });
            handler.reject(
              DioException.badResponse(
                statusCode: 401,
                requestOptions: request,
                response: Response(
                  requestOptions: request,
                  statusCode: 401,
                  data: {'success': false, 'message': 'Sesi berakhir'},
                ),
              ),
            );
          },
        ),
      );
      await expectLater(
        repository.list(page: 1, search: '', category: ''),
        throwsA(
          isA<UnauthorizedException>().having(
            (error) => error.message,
            'message',
            'Sesi berakhir',
          ),
        ),
      );
    },
  );
}
