import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_finder/core/network/network_providers.dart';
import 'package:path_finder/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:path_finder/features/dashboard/presentation/widgets/dashboard_bottom_navbar.dart';

void main() {
  group('DashboardPage & Navbar Tests', () {
    testWidgets('renders all 4 navbar menu items', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: DashboardPage()));

      expect(find.byType(DashboardBottomNavbar), findsOneWidget);
      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('Lowongan'), findsOneWidget);
      expect(find.text('Lamaran'), findsOneWidget);
      expect(find.text('Profil'), findsOneWidget);
    });

    testWidgets('shows Beranda by default with greeting and story banner', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: DashboardPage()));

      expect(find.text('Halo, Mahasiswa 👋'), findsOneWidget);
      expect(
        find.text('Ceritakan Dirimu untuk Rekomendasi Lowongan'),
        findsOneWidget,
      );
      expect(find.text('Status Lamaran Terkini'), findsOneWidget);
    });

    testWidgets('opens Lowongan, filters and changes server pages', (
      WidgetTester tester,
    ) async {
      final requests = <Map<String, dynamic>>[];
      final dio = Dio();
      addTearDown(() => dio.close(force: true));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            requests.add(request.queryParameters);
            final page = request.queryParameters['page'];
            handler.resolve(
              Response(
                requestOptions: request,
                data: {
                  'success': true,
                  'paging': {'total_page': 2},
                  'data': [
                    {
                      'title': 'Lowongan API $page',
                      'company': 'PT Contoh',
                      'location': 'Bandung',
                      'work_type': 'Hybrid',
                      'category': 'Software Engineer Intern',
                      'description': 'Deskripsi API',
                      'required_skills': ['Dart'],
                    },
                  ],
                },
              ),
            );
          },
        ),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [dioClientProvider.overrideWithValue(dio)],
          child: const MaterialApp(home: DashboardPage()),
        ),
      );
      expect(requests, isEmpty);
      await tester.tap(find.text('Lowongan'));
      await tester.pumpAndSettle();

      expect(find.text('Daftar Lowongan IT'), findsOneWidget);
      expect(find.text('Lowongan API 1'), findsOneWidget);
      expect(find.text('Rekomendasi Matching (AI)'), findsNothing);
      expect(find.text('Lamar Sekarang'), findsNothing);

      await tester.ensureVisible(find.text('Selanjutnya'));
      await tester.tap(find.text('Selanjutnya'));
      await tester.pumpAndSettle();
      expect(find.text('Lowongan API 2'), findsOneWidget);
      expect(requests.last['page'], 2);

      await tester.ensureVisible(find.byType(TextField));
      await tester.enterText(find.byType(TextField), ' Flutter ');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(requests.last['page'], 1);
      expect(requests.last['search'], 'Flutter');

      await tester.tap(find.text('Software Engineer Intern'));
      await tester.pumpAndSettle();
      expect(requests.last['category'], 'Software Engineer Intern');
      expect(requests.last['search'], 'Flutter');
    });

    testWidgets('switches to Lamaran tab when tapped', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: DashboardPage()));

      await tester.tap(find.text('Lamaran'));
      await tester.pumpAndSettle();

      expect(find.text('Status Lamaran'), findsOneWidget);
      expect(find.textContaining('PT Tokopedia'), findsWidgets);
      expect(find.text('Seleksi Berkas'), findsWidgets);
    });

    testWidgets(
      'displays applications list with Menunggu, Diterima, Ditolak indicators and supports filtering',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const MaterialApp(home: DashboardPage(initialIndex: 2)),
        );
        await tester.pumpAndSettle();

        // Check header and summary indicators
        expect(find.text('Riwayat Lamaran'), findsOneWidget);
        expect(find.textContaining('Total Lamaran'), findsWidgets);
        expect(find.text('Menunggu'), findsWidgets);
        expect(find.text('Diterima'), findsWidgets);
        expect(find.text('Ditolak'), findsWidgets);

        // Filter by 'Ditolak'
        await tester.tap(find.widgetWithText(InkWell, 'Ditolak').first);
        await tester.pumpAndSettle();

        expect(find.text('UI/UX Designer Intern'), findsOneWidget);
        expect(find.textContaining('Bukalapak'), findsOneWidget);
        expect(find.text('Backend Engineer Intern'), findsNothing);

        // Filter by 'Diterima'
        await tester.tap(find.widgetWithText(InkWell, 'Diterima').first);
        await tester.pumpAndSettle();

        expect(find.text('Mobile App Developer Apprentice'), findsOneWidget);
        expect(find.textContaining('Shopee Indonesia'), findsOneWidget);
        expect(find.text('UI/UX Designer Intern'), findsNothing);

        // Reset filter by tapping 'Semua'
        await tester.tap(find.widgetWithText(InkWell, 'Semua'));
        await tester.pumpAndSettle();

        expect(find.text('Backend Engineer Intern'), findsOneWidget);
        expect(find.text('Mobile App Developer Apprentice'), findsOneWidget);
        expect(find.text('UI/UX Designer Intern'), findsOneWidget);

        // Tap a card to open detail bottom sheet
        await tester.tap(find.text('Mobile App Developer Apprentice'));
        await tester.pumpAndSettle();

        expect(find.text('Catatan Status'), findsOneWidget);
        expect(find.text('Tutup'), findsOneWidget);

        // Close bottom sheet
        await tester.tap(find.text('Tutup'));
        await tester.pumpAndSettle();

        expect(find.text('Catatan Status'), findsNothing);
      },
    );

    testWidgets('switches to Profil tab when tapped', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: DashboardPage()));

      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();

      expect(find.text('Profil Mahasiswa'), findsOneWidget);
      expect(find.text('Riwayat Cerita & Analisis Minat'), findsOneWidget);
      expect(find.text('Keluar dari Akun'), findsOneWidget);
    });
  });
}
