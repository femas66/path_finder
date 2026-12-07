import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:path_finder/app/router.dart';
import 'package:path_finder/core/network/network_providers.dart';
import 'package:path_finder/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:path_finder/features/dashboard/presentation/pages/job_detail_page.dart';
import 'package:path_finder/features/dashboard/presentation/pages/student_profile_page.dart';

void main() {
  late List<RequestOptions> requests;
  late Dio dio;
  late Map<String, dynamic> profile;
  late List<Map<String, dynamic>> applications;
  late bool rejectApply;
  late String jobStatus;

  setUp(() {
    requests = [];
    profile = {'name': 'Ayu Mahasiswa', 'email': 'ayu@example.test'};
    applications = [];
    rejectApply = false;
    jobStatus = 'aktif';
    dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          requests.add(request);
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
              data = job;
            case '/api/mahasiswa/applications':
              data = applications;
            case '/api/mahasiswa/profile':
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
          builder: (_, _) => const DashboardPage(),
        ),
        GoRoute(
          path: AppRoutePaths.studentProfile,
          builder: (_, _) => const StudentProfilePage(),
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
        overrides: [dioClientProvider.overrideWithValue(dio)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    final target = find.text(text).first;
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('home renders API summary and navigates by ID to fresh detail', (
    tester,
  ) async {
    applications.add({
      'job_id': 'job-1',
      'job_title': 'Lamaran API',
      'company': 'PT Contoh',
      'status': 'accepted',
      'created_at': '2026-12-07T08:00:00Z',
    });
    await open(tester);
    expect(find.text('Halo, Mahasiswa 👋'), findsOneWidget);
    expect(find.text('Lamaran API'), findsOneWidget);
    expect(find.text('Diterima'), findsOneWidget);
    expect(
      find.text('Analisis cerita untuk melihat rekomendasi.'),
      findsOneWidget,
    );
    expect(
      requests.map((r) => r.path),
      unorderedEquals(['/api/jobs', '/api/mahasiswa/applications']),
    );
    await tap(tester, 'Lowongan API 1');
    expect(find.text('Lowongan API Detail'), findsOneWidget);
    expect(requests.last.path, '/api/jobs/job-1');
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
      await tap(tester, 'Lamar Sekarang');
      await tap(tester, 'Kirim Lamaran');
      expect(find.text('Lamaran Terkirim'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Flutter API'), findsOneWidget);
      await tap(tester, 'Lamaran');
      expect(find.text('Riwayat Lamaran'), findsOneWidget);
      expect(find.text('Flutter API'), findsOneWidget);
      expect(find.text('Seleksi Berkas'), findsNothing);
      await tap(tester, 'Ditolak (0)');
      expect(find.text('Tidak ada lamaran dengan status ini.'), findsOneWidget);
    },
  );
}
