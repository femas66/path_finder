import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_finder/core/errors/app_exception.dart';
import 'package:path_finder/core/network/dio_client.dart';
import 'package:path_finder/features/recommendation/data/recommendation_remote_source.dart';

void main() {
  test(
    'posts only consent and decodes Go data; unavailable is not a result',
    () async {
      final dio = createDioClient(getToken: () async => 'test-token');
      addTearDown(() => dio.close(force: true));
      var unavailable = false;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            expect(request.method, 'POST');
            expect(request.path, '/api/recommendations');
            expect(request.headers['Authorization'], 'Bearer test-token');
            expect(request.data, {'consent_at': '2026-12-07T08:30:00.000Z'});
            if (unavailable) {
              final response = Response(
                requestOptions: request,
                statusCode: 503,
              );
              handler.reject(
                DioException.badResponse(
                  statusCode: 503,
                  requestOptions: request,
                  response: response,
                ),
              );
              return;
            }
            handler.resolve(
              Response(
                requestOptions: request,
                data: {
                  'success': true,
                  'data': {
                    'student_id': 'student-1',
                    'top_k': 3,
                    'status': 'parsial',
                    'items': [
                      {
                        'job_id': 'job-1',
                        'title': 'Flutter Intern',
                        'matching_score': null,
                        'readiness_score': 3,
                      },
                    ],
                  },
                },
              ),
            );
          },
        ),
      );
      final source = RecommendationRemoteSource(dio);
      final consent = DateTime.parse('2026-12-07T15:30:00+07:00');
      final result = (await source.generate(consentAt: consent)).data!
          .toEntity();
      expect(result.items.single.jobId, 'job-1');
      expect(result.items.single.matchingScore, isNull);
      expect(result.items.single.readinessScore, 3);
      expect(result.profile.hasSkills, isFalse);
      unavailable = true;
      await expectLater(
        source.generate(consentAt: consent),
        throwsA(isA<ServerException>()),
      );
    },
  );
}
