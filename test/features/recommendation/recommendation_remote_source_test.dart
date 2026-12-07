import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_finder/core/errors/app_exception.dart';
import 'package:path_finder/core/network/dio_client.dart';
import 'package:path_finder/features/recommendation/data/recommendation_remote_source.dart';

class _RejectingAdapter implements HttpClientAdapter {
  int posts = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    posts++;
    expect(options.method, 'POST');
    expect(options.path, '/api/recommendations');
    expect(options.contentType, 'application/json');
    final body = await utf8.decoder.bind(requestStream!).join();
    expect(jsonDecode(body), {'consent_at': '2026-12-07T08:30:00.123456Z'});
    return ResponseBody.fromString(
      '{"success":false,"message":"Invalid recommendation request"}',
      400,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('sends one JSON POST, without fallback on HTTP 400', () async {
    final adapter = _RejectingAdapter();
    final dio = createDioClient()..httpClientAdapter = adapter;
    addTearDown(() => dio.close(force: true));
    await expectLater(
      RecommendationRemoteSource(
        dio,
      ).generate(consentAt: DateTime.parse('2026-12-07T15:30:00.123456+07:00')),
      throwsA(
        isA<ValidationException>().having((e) => e.statusCode, 'status', 400),
      ),
    );
    expect(adapter.posts, 1);
  });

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
