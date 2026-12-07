import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_finder/app/app.dart';
import 'package:path_finder/app/router.dart';
import 'package:path_finder/features/auth/domain/entities/auth_session.dart';
import 'package:path_finder/features/auth/domain/entities/auth_user.dart';
import 'package:path_finder/features/auth/presentation/providers/auth_controller.dart';
import 'package:path_finder/features/auth/presentation/providers/authenticated_client.dart';
import 'package:path_finder/features/dashboard/presentation/pages/student_notifications_page.dart';

class _StudentAuth extends AuthController {
  @override
  AuthSession build() => const AuthSession(
    token: 'test',
    user: AuthUser(id: 'student', name: 'Ayu', email: '', role: 'mahasiswa'),
  );
}

double _contrast(Color a, Color b) {
  final first = a.computeLuminance();
  final second = b.computeLuminance();
  return first > second
      ? (first + .05) / (second + .05)
      : (second + .05) / (first + .05);
}

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('student routes use neutral surfaces and Sen ($brightness)', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final dio = Dio()
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (request, handler) {
              final Object data = switch (request.path) {
                '/api/jobs' => [],
                '/api/mahasiswa/profile' => {
                  'name': 'Ayu',
                  'email': 'ayu@example.test',
                },
                '/api/mahasiswa/applications' => [
                  {
                    'job_id': 'test',
                    'job_title': 'Magang Flutter',
                    'company': 'PT Contoh',
                    'status': 'pending',
                    'created_at': '2026-12-07T12:00:00',
                  },
                ],
                _ => throw StateError('Unexpected request: ${request.path}'),
              };
              handler.resolve(
                Response(
                  requestOptions: request,
                  data: {'success': true, 'data': data},
                ),
              );
            },
          ),
        );
      addTearDown(() => dio.close(force: true));
      final container = ProviderContainer(
        overrides: [
          authControllerProvider.overrideWith(_StudentAuth.new),
          dioClientProvider.overrideWithValue(dio),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(container: container, child: const App()),
      );
      await tester.pumpAndSettle();
      expect(find.text('PT Contoh • Mon, Dec 7'), findsOneWidget);
      await tester.tap(find.byTooltip('Status Analisis'));
      await tester.pumpAndSettle();

      final page = find.byType(StudentNotificationsPage);
      expect(page, findsOneWidget);
      final theme = Theme.of(tester.element(page));
      final colors = theme.colorScheme;
      final canvas = theme.scaffoldBackgroundColor;
      expect(theme.brightness, brightness);
      final scaffold = find.descendant(
        of: page,
        matching: find.byType(Scaffold),
      );
      final appBar = find.descendant(of: page, matching: find.byType(AppBar));
      final scaffoldMaterial = find
          .descendant(of: scaffold, matching: find.byType(Material))
          .first;
      final appBarMaterial = find
          .descendant(of: appBar, matching: find.byType(Material))
          .first;
      expect(tester.widget<Material>(scaffoldMaterial).color, canvas);
      expect(tester.widget<Material>(appBarMaterial).color, colors.surface);
      if (brightness == Brightness.light) {
        expect(canvas, const Color(0xFFF8FAFC));
        expect(colors.surface, Colors.white);
        expect(colors.surfaceContainerHigh, const Color(0xFFEDF2F7));
        expect(colors.primary, const Color(0xFF206BDF));
      } else {
        expect(canvas.computeLuminance(), lessThan(.1));
        expect(colors.surface.computeLuminance(), lessThan(.1));
      }
      RenderParagraph paragraph(String text) =>
          tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.text(text),
              matching: find.byType(RichText),
            ),
          );
      final title = paragraph('Status Analisis').text.style!;
      final body = paragraph('Belum ada analisis pada sesi ini.').text.style!;
      expect(
        title.fontFamily,
        GoogleFonts.sen(fontWeight: FontWeight.bold).fontFamily,
      );
      expect(body.fontFamily, 'Sen');
      expect(
        _contrast(title.color!, colors.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(_contrast(body.color!, canvas), greaterThanOrEqualTo(4.5));
      expect(
        _contrast(colors.onPrimary, colors.primary),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(colors.onSecondaryContainer, colors.secondaryContainer),
        greaterThanOrEqualTo(4.5),
      );

      final router = container.read(appRouterProvider);
      router.go(AppRoutePaths.studentProfile);
      await tester.pumpAndSettle();
      final field = tester.widget<EditableText>(
        find.byType(EditableText).first,
      );
      expect(field.style.fontFamily, 'Sen');
      final input = tester.widget<InputDecorator>(
        find.byType(InputDecorator).first,
      );
      expect(input.decoration.fillColor, colors.surfaceContainerLowest);
      expect(
        _contrast(field.style.color!, input.decoration.fillColor!),
        greaterThanOrEqualTo(4.5),
      );

      router.go(AppRoutePaths.recommendation);
      await tester.pumpAndSettle();
      expect(paragraph('Rekomendasi untukmu').text.style!.fontFamily, 'Sen');
      await tester.tap(find.byTooltip('Analisis ulang'));
      await tester.pumpAndSettle();
      expect(
        paragraph('Analisis cerita terakhir?').text.style!.fontFamily,
        'Sen',
      );
      expect(paragraph('Setuju & Analisis').text.style!.fontFamily, 'Sen');
      final dialogMaterial = find
          .descendant(of: find.byType(Dialog), matching: find.byType(Material))
          .first;
      expect(
        tester.widget<Material>(dialogMaterial).color,
        colors.surfaceContainerHigh,
      );
    });
  }

  testWidgets(
    'Sen is bundled for both Material and explicit GoogleFonts styles',
    (tester) async {
      await tester.runAsync(() async {
        GoogleFonts.config.allowRuntimeFetching = false;
        addTearDown(() => GoogleFonts.config.allowRuntimeFetching = true);
        final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
        for (final (weight, variant) in [
          (FontWeight.w400, 'Regular'),
          (FontWeight.w500, 'Medium'),
          (FontWeight.w600, 'SemiBold'),
          (FontWeight.w700, 'Bold'),
          (FontWeight.w800, 'ExtraBold'),
        ]) {
          final asset = 'assets/fonts/Sen-$variant.ttf';
          expect(manifest.listAssets(), contains(asset));
          expect((await rootBundle.load(asset)).lengthInBytes, greaterThan(0));
          GoogleFonts.sen(fontWeight: weight);
        }
        await GoogleFonts.pendingFonts();
      });
    },
  );
}
