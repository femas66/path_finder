import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_finder/features/auth/presentation/providers/auth_controller.dart';
import 'package:path_finder/features/company/domain/models/company_job.dart';
import 'package:path_finder/features/company/presentation/providers/company_jobs_provider.dart';
import 'package:path_finder/features/company/presentation/widgets/tabs/post_job_tab.dart';

import 'candidates_tab_test.dart' show MitraAuth, NoSession;
import 'company_jobs_test_support.dart';

void main() {
  Future<void> mount(
    WidgetTester tester,
    FakeJobsRepository repo, {
    ValueChanged<CompanyJob>? created,
    bool signedIn = true,
    double textScale = 1,
    Brightness brightness = Brightness.light,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(
            signedIn ? MitraAuth.new : NoSession.new,
          ),
          companyJobsRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp(
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF2373F4),
              brightness: brightness,
            ),
          ),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: PostJobTab(onJobCreated: created ?? (_) {}),
        ),
      ),
    );
  }

  Future<void> fill(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(const Key('category')));
    await tester.pump();
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('category')),
        matching: find.byIcon(Icons.arrow_drop_down),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(jobCategories[2]).last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('work_type')));
    await tester.pump();
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('work_type')),
        matching: find.byIcon(Icons.arrow_drop_down),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hybrid').last);
    await tester.pumpAndSettle();
    for (final entry in {
      'title': ' Flutter Intern ',
      'location': 'Bandung',
      'description': 'Mengembangkan aplikasi mobile bersama tim.',
      'required_skills': 'Flutter, Dart',
      'optional_skills': 'Git',
      'source_url': 'https://example.com/jobs',
    }.entries) {
      await tester.enterText(find.byKey(Key(entry.key)), entry.value);
    }
  }

  Future<void> submit(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Publikasikan Lowongan'));
    await tester.pump();
    await tester.tap(find.text('Publikasikan Lowongan'));
    await tester.pump();
  }

  testWidgets('empty validation; unsupported fields absent', (tester) async {
    final repo = FakeJobsRepository();
    await mount(tester, repo);
    await submit(tester);
    expect(find.text('Isi 3–150 karakter'), findsOneWidget);
    expect(find.text('Isi 20–10000 karakter'), findsOneWidget);
    expect(find.text('Pilih kategori resmi'), findsOneWidget);
    expect(find.text('Pilih tipe kerja'), findsOneWidget);
    expect(find.textContaining('Kuota'), findsNothing);
    expect(repo.creates, isEmpty);
  });
  testWidgets(
    'pending submit disables duplicates; success uses server result and resets',
    (tester) async {
      final repo = FakeJobsRepository()
        ..pendingCreate = Completer<CompanyJob>();
      CompanyJob? created;
      await mount(tester, repo, created: (job) => created = job);
      await fill(tester);
      await submit(tester);
      await tester.pump();
      expect(find.text('Menyimpan...'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      expect(repo.creates.single.title, 'Flutter Intern');
      expect(repo.creates.single.requiredSkills, ['Flutter', 'Dart']);
      repo.pendingCreate!.complete(jobFixture('server-id'));
      await tester.pumpAndSettle();
      expect(created!.id, 'server-id');
      expect(
        tester
            .widget<TextFormField>(find.byKey(const Key('title')))
            .controller!
            .text,
        '',
      );
    },
  );
  testWidgets('failure preserves draft and supports retry', (tester) async {
    final repo = FakeJobsRepository()..fail = true;
    await mount(tester, repo);
    await fill(tester);
    await submit(tester);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextFormField>(find.byKey(const Key('title')))
          .controller!
          .text,
      ' Flutter Intern ',
    );
    expect(repo.creates.length, 1);
    repo.fail = false;
    await submit(tester);
    await tester.pumpAndSettle();
    expect(repo.creates.length, 2);
    expect(find.text('Lowongan berhasil disimpan'), findsOneWidget);
  });
  testWidgets('creation rejects missing session', (tester) async {
    final repo = FakeJobsRepository();
    await mount(tester, repo, signedIn: false);
    await fill(tester);
    await submit(tester);
    await tester.pumpAndSettle();
    expect(repo.creates, isEmpty);
  });
  for (final brightness in Brightness.values) {
    testWidgets('field contrast and accessible label in $brightness', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      try {
        await mount(tester, FakeJobsRepository(), brightness: brightness);
        final title = find.byKey(const Key('title'));
        final input = find.descendant(
          of: title,
          matching: find.byType(TextField),
        );
        final decoration = tester.widget<TextField>(input).decoration!;
        double contrast(Color color) {
          final background = decoration.fillColor!.computeLuminance();
          final foreground = color.computeLuminance();
          return foreground > background
              ? (foreground + .05) / (background + .05)
              : (background + .05) / (foreground + .05);
        }

        expect(
          contrast(decoration.hintStyle!.color!),
          greaterThanOrEqualTo(4.5),
        );
        for (final border in [
          decoration.enabledBorder!,
          decoration.focusedBorder!,
          decoration.errorBorder!,
        ]) {
          expect(contrast(border.borderSide.color), greaterThanOrEqualTo(3));
        }
        expect(find.bySemanticsLabel(RegExp('Judul posisi')), findsOneWidget);
        expect(tester.getSize(input).height, greaterThanOrEqualTo(48));
      } finally {
        semantics.dispose();
      }
    });
  }

  testWidgets('320px tab publishes at 200% text scaling', (tester) async {
    tester.view.physicalSize = const Size(320, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final repo = FakeJobsRepository();
    await mount(tester, repo, textScale: 2);
    for (final heading in ['Detail posisi', 'Keahlian', 'Tautan lowongan']) {
      expect(find.text(heading), findsOneWidget);
    }
    await submit(tester);
    expect(repo.creates, isEmpty);
    await fill(tester);
    await submit(tester);
    await tester.pumpAndSettle();
    expect(repo.creates.single.category, jobCategories[2]);
    expect(repo.creates.single.workType, 'Hybrid');
    expect(repo.creates.single.sourceUrl, 'https://example.com/jobs');
    expect(tester.takeException(), isNull);
  });
}
