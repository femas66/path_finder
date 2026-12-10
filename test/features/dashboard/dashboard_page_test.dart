import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:path_finder/app/router.dart';
import 'package:path_finder/app/theme.dart';
import 'package:path_finder/core/errors/app_exception.dart';
import 'package:path_finder/features/auth/presentation/providers/authenticated_client.dart';
import 'package:path_finder/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:path_finder/features/dashboard/presentation/pages/job_detail_page.dart';
import 'package:path_finder/features/dashboard/presentation/pages/student_profile_page.dart';

import 'package:path_finder/features/auth/domain/entities/auth_session.dart';
import 'package:path_finder/features/auth/domain/entities/auth_user.dart';
import 'package:path_finder/features/auth/presentation/providers/auth_controller.dart';
import 'package:path_finder/features/recommendation/data/models/recommendation_model.dart';
import 'package:path_finder/features/recommendation/domain/entities/recommendation.dart';
import 'package:path_finder/features/recommendation/presentation/providers/recommendation_controller.dart';

class _Auth extends AuthController {
  _Auth(this.logoutResult);
  final Future<void> Function() logoutResult;

  @override
  Future<void> logout() async {
    state = await AsyncValue.guard(() async {
      await logoutResult();
      return null;
    });
  }

  @override
  AuthSession build() => const AuthSession(
    token: 'fake',
    user: AuthUser(id: 'student-1', name: '', email: '', role: 'mahasiswa'),
  );
}

class _Analysis extends RecommendationController {
  Future<void> completeFrom(Future<Recommendation> result) async {
    state = const AsyncLoading();
    state = AsyncData(await result);
  }

  _Analysis(this.result);
  final Recommendation? result;

  @override
  Recommendation? build() => result;
}

Recommendation analysis(
  String studentId,
  Object? score, {
  String jobId = 'job-1',
}) => RecommendationModel.fromJson({
  'student_id': studentId,
  'items': [
    {
      'job_id': jobId,
      'title': 'Lowongan API 1',
      'matching_score': score,
      'readiness_score': 98,
      'cosine_similarity': 0.72,
      'score_status': 'ok',
    },
  ],
}).toEntity();

void main() {
  late List<RequestOptions> requests;
  late Dio dio;
  late Map<String, dynamic> profile;
  late List<Map<String, dynamic>> applications;
  late bool rejectApply;
  late bool failHomeReads;
  String? profileError;
  String? profileUpdateError;
  late Future<void> Function() logoutResult;
  Completer<void>? applicationsResponse;
  late String jobStatus;
  late String detailJobId;
  Recommendation? recommendation;

  setUp(() {
    requests = [];
    profile = {'name': 'Ayu Mahasiswa', 'email': 'ayu@example.test'};
    applications = [];
    rejectApply = false;
    failHomeReads = false;
    profileError = null;
    profileUpdateError = null;
    logoutResult = () async {};
    applicationsResponse = null;
    jobStatus = 'aktif';
    detailJobId = 'job-1';
    recommendation = null;
    dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) async {
          requests.add(request);
          if (request.path == '/api/mahasiswa/applications') {
            await applicationsResponse?.future;
          }
          if (failHomeReads &&
              (request.path == '/api/jobs' ||
                  request.path == '/api/mahasiswa/applications')) {
            handler.reject(
              DioException.badResponse(
                statusCode: 503,
                requestOptions: request,
                response: Response(requestOptions: request, statusCode: 503),
              ),
            );
            return;
          }
          final job = {
            'id': 'job-1',
            'status': jobStatus,
            'mitra_id': 'mitra-1',
            'title':
                'Lowongan API ${request.queryParameters['page'] ?? 'Detail'}',
            'company': 'PT Contoh',
            'location': 'Bandung',
            'work_type': 'Hybrid',
            'category': 'Software Engineer Intern',
            'description': 'Deskripsi API',
            'required_skills': ['Dart'],
          };
          final application = {
            'id': 'application-1',
            'job_id': 'job-1',
            'job_title': 'Flutter API',
            'company': 'PT Contoh',
            'status': 'pending',
            'created_at': '2026-12-07T08:00:00Z',
          };
          final Object data;
          switch (request.path) {
            case '/api/jobs':
              data = [job];
            case '/api/jobs/job-1':
              data = {...job, 'id': detailJobId};
            case '/api/mahasiswa/applications':
              data = applications;
            case '/api/mahasiswa/profile':
              final error = request.method == 'PATCH'
                  ? profileUpdateError
                  : profileError;
              if (error != null) {
                handler.resolve(
                  Response(
                    requestOptions: request,
                    data: {'success': false, 'message': error},
                  ),
                );
                return;
              }
              if (request.method == 'PATCH') {
                profile.addAll(request.data as Map<String, String>);
              }
              data = profile;
            case '/api/jobs/job-1/apply':
              if (rejectApply) {
                handler.reject(
                  DioException.badResponse(
                    statusCode: 400,
                    requestOptions: request,
                    response: Response(
                      requestOptions: request,
                      statusCode: 400,
                      data: {
                        'success': false,
                        'message': 'Anda sudah memiliki lamaran aktif.',
                      },
                    ),
                  ),
                );
                return;
              }
              applications.add(application);
              data = application;
            default:
              fail('Unexpected API call: ${request.method} ${request.path}');
          }
          handler.resolve(
            Response(
              requestOptions: request,
              statusCode: request.path.endsWith('/apply') ? 201 : 200,
              data: {
                'success': true,
                'paging': {'total_page': 2},
                'data': data,
              },
            ),
          );
        },
      ),
    );
  });
  tearDown(() => dio.close(force: true));

  Future<void> open(
    WidgetTester tester, [
    String location = AppRoutePaths.dashboard,
  ]) async {
    await tester.binding.setSurfaceSize(const Size(600, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final router = GoRouter(
      initialLocation: location,
      routes: [
        GoRoute(
          path: AppRoutePaths.dashboard,
          builder: (_, state) => DashboardPage(
            initialIndex: state.uri.queryParameters['tab'] == 'profile' ? 3 : 0,
          ),
        ),
        GoRoute(
          path: AppRoutePaths.login,
          builder: (_, _) => const Scaffold(body: Text('Halaman masuk')),
        ),
        GoRoute(
          path: AppRoutePaths.recommendation,
          builder: (_, _) =>
              Scaffold(appBar: AppBar(title: const Text('Hasil analisis'))),
        ),
        GoRoute(
          path: AppRoutePaths.studentProfile,
          builder: (_, _) => const StudentProfilePage(),
        ),
        GoRoute(
          path: AppRoutePaths.story,
          builder: (_, _) =>
              Scaffold(appBar: AppBar(title: const Text('Cerita Diri'))),
        ),
        GoRoute(
          path: '${AppRoutePaths.jobDetail}/:id',
          builder: (_, state) =>
              JobDetailPage(jobId: state.pathParameters['id']!),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dioClientProvider.overrideWithValue(dio),
          authControllerProvider.overrideWith(() => _Auth(logoutResult)),
          recommendationControllerProvider.overrideWith(
            () => _Analysis(recommendation),
          ),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
        ),
      ),
    );
    await tester.pump();
    if (!failHomeReads && applicationsResponse == null) {
      await tester.pumpAndSettle();
    }
  }

  Future<void> tap(WidgetTester tester, String text) async {
    final target = find.text(text).first;
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'dashboard offers one completion notification with results action',
    (tester) async {
      await open(tester);
      final context = tester.element(find.byType(DashboardPage));
      final container = ProviderScope.containerOf(context, listen: false);
      final controller = container.read(
        recommendationControllerProvider.notifier,
      ) as _Analysis;
      final response = Completer<Recommendation>();
      final pending = controller.completeFrom(response.future);
      await tester.pump();
      expect(find.byType(SnackBar), findsNothing);
      response.complete(analysis('student-1', 80));
      await pending;
      await tester.pumpAndSettle();
      expect(find.text('Analisis selesai.'), findsOneWidget);
      await tap(tester, 'Lihat hasil');
      expect(find.text('Hasil analisis'), findsOneWidget);
    },
  );

  for (final hasAnalysis in [false, true]) {
    testWidgets('home omits empty sections and gaps (analysis: $hasAnalysis)', (
      tester,
    ) async {
      if (hasAnalysis) {
        recommendation = RecommendationModel.fromJson({
          'student_id': 'student-1',
          'items': [],
        }).toEntity();
      }
      applicationsResponse = Completer<void>();
      await open(tester);
      expect(find.text('Status Lamaran Terkini'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsWidgets);
      applicationsResponse!.complete();
      await tester.pumpAndSettle();

      for (final text in [
        'Status Lamaran Terkini',
        'Lihat Semua',
        'Belum ada lamaran',
        'Rekomendasi Lowongan Untukmu',
        'Lihat Analisis',
        'Analisis cerita untuk melihat rekomendasi.',
        'Belum ada lowongan yang direkomendasikan.',
      ]) {
        expect(find.text(text), findsNothing);
      }
      final banner = find
          .ancestor(
            of: find.text('Ceritakan Dirimu untuk Rekomendasi Lowongan'),
            matching: find.byType(Container),
          )
          .first;
      final jobsHeader = find
          .ancestor(of: find.text('Lowongan Aktif'), matching: find.byType(Row))
          .first;
      expect(
        tester.getTopLeft(jobsHeader).dy - tester.getBottomLeft(banner).dy,
        24,
      );
      expect(find.text('Buka Cerita Diri'), findsOneWidget);
      expect(find.byTooltip('Status Analisis'), findsOneWidget);
      await tap(tester, 'Eksplorasi');
      expect(find.text('Filter AI'), findsOneWidget);
    });
  }

  testWidgets('empty application history is centered and refreshable', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, 'Lamaran');

    final message = find.text('Belum ada lamaran');
    expect(message, findsOneWidget);
    expect(find.text('Status Lamaran'), findsOneWidget);
    expect(find.text('Lamaran'), findsOneWidget);
    expect(find.text('Riwayat Lamaran'), findsNothing);
    expect(find.byType(ChoiceChip), findsNothing);
    final scrollable = find.ancestor(
      of: message,
      matching: find.byType(Scrollable),
    );
    expect(tester.getCenter(message), tester.getCenter(scrollable));

    final historyReads = requests.where(
      (r) => r.method == 'GET' && r.path == '/api/mahasiswa/applications',
    );
    final readsBeforeRefresh = historyReads.length;
    await tester.drag(message, const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(historyReads.length, readsBeforeRefresh + 1);
    expect(message, findsOneWidget);
  });

  testWidgets('failed home reads wait for manual retry', (tester) async {
    failHomeReads = true;
    await open(tester);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(seconds: 1));
    }

    const paths = ['/api/jobs', '/api/mahasiswa/applications'];
    expect(requests.map((request) => request.path), unorderedEquals(paths));
    expect(requests.firstWhere((r) => r.path == paths.first).queryParameters, {
      'status': 'aktif',
      'page': 1,
      'size': 10,
    });
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(
      find.text('Server sedang mengalami gangguan (503).'),
      findsNWidgets(2),
    );
    expect(find.text('Coba Lagi'), findsNWidgets(2));
    expect(find.text('Status Lamaran Terkini'), findsOneWidget);

    failHomeReads = false;
    await tap(tester, 'Coba Lagi');
    await tap(tester, 'Coba Lagi');
    expect(
      requests.map((request) => request.path),
      unorderedEquals([...paths, ...paths]),
    );
    expect(find.text('Status Lamaran Terkini'), findsNothing);
    expect(find.text('Belum ada lamaran'), findsNothing);
    expect(find.text('Lowongan API 1'), findsOneWidget);
  });

  testWidgets('home renders API summary and navigates by ID to fresh detail', (
    tester,
  ) async {
    applications.add({
      'job_id': 'job-1',
      'job': {'title': 'Lamaran API', 'company': 'PT Contoh'},
      'status': 'accepted',
      'created_at': '2026-12-07T08:00:00Z',
    });
    await open(tester);
    expect(find.text('Halo, Mahasiswa 👋'), findsOneWidget);
    expect(find.text('Lamaran API'), findsOneWidget);
    expect(find.text('Diterima'), findsOneWidget);
    expect(find.text('Status Lamaran Terkini'), findsOneWidget);
    expect(find.text('Rekomendasi Lowongan Untukmu'), findsNothing);
    expect(
      requests.map((r) => r.path),
      unorderedEquals(['/api/jobs', '/api/mahasiswa/applications']),
    );
    await tap(tester, 'Lowongan API 1');
    expect(find.text('Lowongan API Detail'), findsOneWidget);
    expect(requests.last.path, '/api/jobs/job-1');
    expect(
      find.text('Kamu sudah diterima magang dan tidak dapat melamar lagi.'),
      findsOneWidget,
    );
    expect(find.text('Lamar Sekarang'), findsNothing);
  });

  testWidgets('pending on another vacancy blocks apply until status refresh', (
    tester,
  ) async {
    applications.add({
      'job_id': 'other-job',
      'status': 'pending',
      'created_at': '2026-12-07T08:00:00Z',
    });
    await open(tester, AppRoutePaths.job('job-1'));
    expect(find.text('Lamar Sekarang'), findsNothing);
    applications.single['status'] = 'rejected';
    await tap(tester, 'Perbarui Status Lamaran');
    expect(find.text('Lamar Sekarang'), findsOneWidget);
    expect(requests.where((r) => r.method == 'POST'), isEmpty);
  });

  testWidgets('real score follows the job ID from home to catalog and detail', (
    tester,
  ) async {
    recommendation = analysis('student-1', 1);
    await open(tester);
    expect(find.text('1% Cocok dengan Ceritamu'), findsOneWidget);
    expect(find.text('Status Lamaran Terkini'), findsNothing);
    expect(find.text('Rekomendasi Lowongan Untukmu'), findsOneWidget);
    await tap(tester, 'Lihat Analisis');
    expect(find.text('Hasil analisis'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(tester, 'Lowongan');
    expect(find.text('1% Cocok dengan Ceritamu'), findsOneWidget);
    await tap(tester, 'Filter AI');
    expect(find.text('Lowongan API Detail'), findsOneWidget);
    expect(find.text('1% Cocok dengan Ceritamu'), findsOneWidget);
    await tap(tester, 'Lowongan API Detail');
    expect(find.text('1% Cocok dengan Ceritamu'), findsOneWidget);
    expect(requests.every((request) => request.method == 'GET'), isTrue);
  });

  for (final (label, result) in [
    ('no score', analysis('student-1', null)),
    ('fractional score', analysis('student-1', 0.72)),
    ('out-of-range score', analysis('student-1', 101)),
    ('other student', analysis('student-2', 99)),
  ]) {
    testWidgets('AI filter excludes $label', (tester) async {
      recommendation = result;
      await open(tester);
      await tap(tester, 'Lowongan');
      expect(find.textContaining('Cocok dengan Ceritamu'), findsNothing);
      await tap(tester, 'Filter AI');
      expect(find.text('Lihat Analisis'), findsOneWidget);
      expect(
        requests.any((request) => request.path == '/api/jobs/job-1'),
        isFalse,
      );
    });
  }

  testWidgets('AI filter refuses mismatched detail', (tester) async {
    recommendation = analysis('student-1', 100);
    detailJobId = 'different-job';
    await open(tester);
    await tap(tester, 'Lowongan');
    await tap(tester, 'Filter AI');
    expect(find.text('Coba Lagi'), findsOneWidget);
    expect(find.textContaining('Cocok dengan Ceritamu'), findsNothing);
  });

  testWidgets('same title is not a score match, zero remains a valid score', (
    tester,
  ) async {
    recommendation = analysis('student-1', 0, jobId: 'other-job');
    await open(tester);
    await tap(tester, 'Lowongan');
    expect(find.textContaining('Cocok dengan Ceritamu'), findsNothing);
    expect(recommendation!.items.single.matchingScore, 0);
  });

  testWidgets('catalog still uses server filters and pagination', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, 'Lowongan');
    await tap(tester, 'Selanjutnya');
    expect(find.text('Lowongan API 2'), findsOneWidget);
    expect(requests.last.queryParameters['page'], 2);
    await tester.enterText(find.byType(TextField), ' Flutter ');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(requests.last.queryParameters['search'], 'Flutter');
    expect(requests.last.queryParameters['page'], 1);
    await tap(tester, 'Software Engineer Intern');
    expect(
      requests.last.queryParameters['category'],
      'Software Engineer Intern',
    );
  });

  final profileRoute = '${AppRoutePaths.dashboard}?tab=profile';

  for (final brightness in Brightness.values) {
    testWidgets('profile wraps identity and shows saved links in $brightness', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      const name = '  Éka   Putri Kusumawardhani  ';
      const email = 'ekaputrikusumawardhani123456789@example.test';
      const location = 'Kecamatan Cibeunying Kaler, Kota Bandung, Jawa Barat';
      profile.addAll({
        'name': name,
        'email': email,
        'nim': '2301040128',
        'location': location,
        'profile_picture': 'https://external.example.test/photo.jpg',
        'portfolio_url': 'https://external.example.test/portfolio',
      });
      await open(tester, profileRoute);
      await tester.binding.setSurfaceSize(const Size(320, 700));
      await tester.pumpAndSettle();

      final title = find.text(name.trim());
      expect(title, findsOneWidget);
      expect(find.text('ÉP'), findsOneWidget);
      final context = tester.element(title);
      expect(Theme.of(context).brightness, brightness);
      expect(Theme.of(context).textTheme.bodyMedium?.fontFamily, 'Sen');
      final colors = Theme.of(context).colorScheme;
      for (final (foreground, background) in [
        (colors.onPrimary, colors.primary),
        (colors.onPrimaryContainer, colors.primaryContainer),
        (colors.onSurface, colors.surfaceContainerLowest),
        (colors.onSurfaceVariant, colors.surfaceContainerLowest),
        (colors.onSurfaceVariant, Theme.of(context).scaffoldBackgroundColor),
      ]) {
        final luminances = [
          foreground.computeLuminance(),
          background.computeLuminance(),
        ]..sort();
        expect(
          (luminances.last + .05) / (luminances.first + .05),
          greaterThanOrEqualTo(4.5),
        );
      }
      expect(
        tester.getSize(find.text(email)).height,
        greaterThan(tester.getSize(find.text('2301040128')).height),
      );
      expect(find.text(location), findsOneWidget);
      expect(find.byType(Image), findsNothing);
      final edit = find.widgetWithText(FilledButton, 'Edit Profil');
      expect(tester.getSize(edit).height, greaterThanOrEqualTo(48));
      final heading = find.text('Kelengkapan Profil');
      expect(
        tester.getTopLeft(heading).dy,
        greaterThan(tester.getBottomLeft(edit).dy),
      );
      await tester.ensureVisible(find.text('CV'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('CV\nBelum diisi'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Foto profil\nTautan tersimpan'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Portofolio\nTautan tersimpan'),
        findsOneWidget,
      );
      expect(requests.map((r) => r.path), ['/api/mahasiswa/profile']);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'profile preserves read retry, edit error, save and story route',
    (tester) async {
      profileError = 'Profil gagal dimuat.';
      await open(tester, profileRoute);
      expect(find.text(profileError!), findsOneWidget);
      expect(find.text('Edit Profil'), findsNothing);
      profileError = null;
      await tap(tester, 'Coba Lagi');
      expect(requests.map((r) => r.method), ['GET', 'GET']);

      await tap(tester, 'Edit Profil');
      expect(find.byType(StudentProfilePage), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).first, 'Bandung');
      profileUpdateError = 'Profil gagal disimpan.';
      await tap(tester, 'Simpan Profil');
      expect(find.text(profileUpdateError!), findsOneWidget);
      profileUpdateError = null;
      await tap(tester, 'Simpan Profil');
      expect(find.text('Profil Mahasiswa'), findsOneWidget);
      expect(find.text('Bandung'), findsOneWidget);
      expect(requests.where((r) => r.method == 'PATCH').map((r) => r.data), [
        {'location': 'Bandung'},
        {'location': 'Bandung'},
      ]);
      await tap(tester, 'Cerita & Rekomendasi');
      expect(find.text('Hasil analisis'), findsOneWidget);
    },
  );

  testWidgets(
    'profile supports primary CV management and ML story resubmit',
    (tester) async {
      await open(tester, profileRoute);
      expect(find.text('Manajemen CV Utama'), findsOneWidget);
      expect(find.text('Lihat CV'), findsNothing);

      await tap(tester, 'Update CV Utama');
      expect(find.text('Update File CV Utama'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'invalid-url');
      await tap(tester, 'Simpan CV Utama');
      expect(
        find.text('Masukkan URL HTTP atau HTTPS yang valid.'),
        findsOneWidget,
      );
      expect(requests.where((r) => r.method == 'PATCH'), isEmpty);

      await tester.enterText(
        find.byType(TextFormField),
        'https://example.test/cv-utama.pdf',
      );
      await tap(tester, 'Simpan CV Utama');
      final patch = requests.singleWhere((r) => r.method == 'PATCH');
      expect(patch.path, '/api/mahasiswa/profile');
      expect(patch.data, {'cv': 'https://example.test/cv-utama.pdf'});
      expect(find.text('https://example.test/cv-utama.pdf'), findsOneWidget);
      expect(find.text('Lihat CV'), findsOneWidget);

      await tap(tester, 'Submit Ulang Cerita ML');
      expect(find.text('Cerita Diri'), findsOneWidget);
    },
  );

  testWidgets(
    'profile disables logout while pending and preserves failure and login',
    (tester) async {
      var result = Completer<void>();
      logoutResult = () => result.future;
      await open(tester, profileRoute);
      await tap(tester, 'Keluar dari Akun');
      final pending = find.widgetWithText(TextButton, 'Sedang keluar…');
      expect(tester.widget<TextButton>(pending).onPressed, isNull);
      result.completeError(const ServerException(message: 'Gagal keluar.'));
      await tester.pumpAndSettle();
      expect(find.text('Gagal keluar.'), findsOneWidget);
      expect(find.text('Halaman masuk'), findsNothing);
      result = Completer<void>()..complete();
      await tap(tester, 'Keluar dari Akun');
      expect(find.text('Halaman masuk'), findsOneWidget);
    },
  );

  testWidgets(
    'incomplete profile skips apply, validates URL and patches profile',
    (tester) async {
      await open(tester, AppRoutePaths.job('job-1'));
      await tap(tester, 'Lamar Sekarang');
      expect(find.text('Profil belum lengkap'), findsOneWidget);
      expect(requests.where((r) => r.method == 'POST'), isEmpty);
      await tap(tester, 'Lengkapi Profil');
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(2), 'file:///tmp/cv.pdf');
      await tap(tester, 'Simpan Profil');
      expect(
        find.text('Masukkan URL HTTP atau HTTPS yang valid.'),
        findsOneWidget,
      );
      expect(requests.where((r) => r.method == 'PATCH'), isEmpty);
      await tester.enterText(fields.at(2), 'https://example.test/cv.pdf');
      await tap(tester, 'Simpan Profil');
      final patch = requests.singleWhere((r) => r.method == 'PATCH');
      expect(patch.path, '/api/mahasiswa/profile');
      expect(patch.data, {'cv': 'https://example.test/cv.pdf'});
      expect(find.text('Detail Magang'), findsOneWidget);
    },
  );

  testWidgets('job closed after confirmation does not submit', (tester) async {
    profile.addAll({
      'profile_picture': 'https://example.test/photo.jpg',
      'cv': 'https://example.test/cv.pdf',
      'portfolio_url': 'https://example.test/portfolio',
    });
    await open(tester, AppRoutePaths.job('job-1'));
    await tap(tester, 'Lamar Sekarang');
    jobStatus = 'ditutup';
    await tap(tester, 'Kirim Lamaran');
    expect(find.text('Lowongan ditutup.'), findsOneWidget);
    expect(requests.where((r) => r.method == 'POST'), isEmpty);
  });

  testWidgets(
    'cancel, server rejection, successful apply and refreshed history',
    (tester) async {
      profile.addAll({
        'profile_picture': 'https://example.test/photo.jpg',
        'cv': 'https://example.test/cv.pdf',
        'portfolio_url': 'https://example.test/portfolio',
      });
      await open(tester);
      await tap(tester, 'Lowongan API 1');
      await tap(tester, 'Lamar Sekarang');
      await tap(tester, 'Batal');
      expect(requests.where((r) => r.method == 'POST'), isEmpty);
      rejectApply = true;
      await tap(tester, 'Lamar Sekarang');
      await tap(tester, 'Kirim Lamaran');
      expect(find.text('Anda sudah memiliki lamaran aktif.'), findsOneWidget);
      expect(requests.last.path, '/api/jobs/job-1/apply');
      expect(requests.last.data, isNull);
      rejectApply = false;
      failHomeReads = false;
      await tap(tester, 'Lamar Sekarang');
      await tap(tester, 'Kirim Lamaran');
      expect(find.text('Lamaran Terkirim'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Flutter API'), findsOneWidget);
      await tap(tester, 'Lihat Semua');
      expect(find.text('Riwayat Lamaran'), findsOneWidget);
      expect(find.text('Flutter API'), findsOneWidget);
      expect(find.text('Seleksi Berkas'), findsNothing);
      await tap(tester, 'Ditolak (0)');
      expect(find.text('Tidak ada lamaran dengan status ini.'), findsOneWidget);
      expect(find.text('Riwayat Lamaran'), findsOneWidget);
      expect(find.text('Semua (1)'), findsOneWidget);
      expect(find.text('Ditolak (0)'), findsOneWidget);
      expect(find.text('Belum ada lamaran'), findsNothing);
    },
  );
}
