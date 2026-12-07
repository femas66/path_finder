import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_finder/core/errors/app_exception.dart';
import 'package:path_finder/features/auth/presentation/providers/auth_controller.dart';
import 'package:path_finder/features/company/domain/company_jobs_repository.dart';
import 'package:path_finder/features/company/presentation/providers/company_jobs_provider.dart';
import 'package:path_finder/features/company/presentation/widgets/tabs/company_home_tab.dart';

import 'candidates_tab_test.dart' show MitraAuth, NoSession;
import 'company_jobs_test_support.dart';

void main() {
  Future<void> mount(
    WidgetTester tester,
    FakeJobsRepository repo, {
    bool signedIn = true,
    VoidCallback? onCreate,
    VoidCallback? onCandidates,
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
          home: CompanyHomeTab(
            onNavigateToPostJob: onCreate ?? () {},
            onNavigateToCandidates: onCandidates ?? () {},
          ),
        ),
      ),
    );
  }

  testWidgets('loading then active jobs; pagination and refresh', (
    tester,
  ) async {
    final repo = FakeJobsRepository()
      ..pendingList = Completer<CompanyJobsPage>();
    await mount(tester, repo);
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Memuat jumlah lowongan…'), findsOneWidget);
    expect(find.text('0 lowongan aktif'), findsNothing);
    repo.pendingList!.complete(CompanyJobsPage([jobFixture()], 1, true, 2));
    await tester.pumpAndSettle();
    repo.pendingList = null;
    expect(find.text('2 lowongan aktif'), findsOneWidget);
    expect(find.text('Flutter Intern job-2'), findsNothing);
    expect(find.textContaining('Kuota'), findsNothing);
    final more = find.text('Muat lebih banyak');
    await Scrollable.ensureVisible(tester.element(more), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(more);
    await tester.pumpAndSettle();
    expect(find.text('Flutter Intern job-2'), findsOneWidget);
    final refresh = tester.widget<RefreshIndicator>(
      find.byType(RefreshIndicator),
    );
    await refresh.onRefresh();
    await tester.pumpAndSettle();
    expect(repo.listCalls, 3);
    expect(find.text('Flutter Intern job-2'), findsNothing);
  });
  testWidgets('empty, error retry, pagination failure retains jobs', (
    tester,
  ) async {
    final repo = FakeJobsRepository()..fail = true;
    await mount(tester, repo);
    await tester.pumpAndSettle();
    expect(find.text('Coba lagi'), findsOneWidget);
    expect(find.text('Jumlah lowongan belum tersedia'), findsOneWidget);
    expect(find.text('0 lowongan aktif'), findsNothing);
    repo.fail = false;
    repo.empty = true;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada lowongan aktif.'), findsOneWidget);
    expect(find.text('0 lowongan aktif'), findsOneWidget);
    repo.empty = false;
    await tester
        .widget<RefreshIndicator>(find.byType(RefreshIndicator))
        .onRefresh();
    await tester.pumpAndSettle();
    repo.fail = true;
    await Scrollable.ensureVisible(
      tester.element(find.text('Muat lebih banyak')),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Muat lebih banyak'));
    await tester.pumpAndSettle();
    expect(find.text('Flutter Intern job-1'), findsOneWidget);
    expect(find.text('Coba muat lagi'), findsOneWidget);
    repo.fail = false;
    await Scrollable.ensureVisible(
      tester.element(find.text('Coba muat lagi')),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Coba muat lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Flutter Intern job-2'), findsOneWidget);
  });
  testWidgets('empty overview has one create action and a candidate shortcut', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var creates = 0;
    var candidates = 0;
    final repo = FakeJobsRepository()..empty = true;
    await mount(
      tester,
      repo,
      onCreate: () => creates++,
      onCandidates: () => candidates++,
    );
    await tester.pumpAndSettle();

    expect(
      find.byWidgetPredicate((widget) => widget is FilledButton),
      findsOneWidget,
    );
    expect(find.byType(OutlinedButton), findsNothing);
    await tester.tap(find.text('Buat Lowongan Baru'));
    await tester.tap(find.text('Lihat Pelamar'));
    expect(creates, 1);
    expect(candidates, 1);
    expect(repo.creates, isEmpty);
  });

  testWidgets(
    'close and reopen require confirmation and refresh active count',
    (tester) async {
      final repo = FakeJobsRepository();
      await mount(tester, repo);
      await tester.pumpAndSettle();
      Future<void> tapLabel(String label) async {
        final target = find.text(label);
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tapLabel('Tutup Lowongan');
      await tapLabel('Batal');
      expect(repo.statusChanges, isEmpty);
      await tapLabel('Tutup Lowongan');
      await tester.tap(find.widgetWithText(FilledButton, 'Tutup Lowongan'));
      await tester.pumpAndSettle();
      expect(repo.statusChanges, [('job-1', true, 'test')]);
      expect(find.text('1 lowongan aktif'), findsOneWidget);
      await tapLabel('Ditutup');
      expect(find.text('Flutter Intern job-1'), findsOneWidget);
      await tapLabel('Buka Kembali');
      await tester.tap(find.widgetWithText(FilledButton, 'Buka Kembali'));
      await tester.pumpAndSettle();
      expect(repo.statusChanges.last, ('job-1', false, 'test'));
      expect(find.text('2 lowongan aktif'), findsOneWidget);
      expect(find.text('Belum ada lowongan ditutup.'), findsOneWidget);
    },
  );

  testWidgets(
    'edit preloads a closed vacancy, keeps failed draft and refreshes on success',
    (tester) async {
      final repo = FakeJobsRepository()..firstClosed = true;
      await mount(tester, repo);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ditutup'));
      await tester.pumpAndSettle();
      final edit = find.text('Edit');
      await tester.ensureVisible(edit);
      await tester.tap(edit);
      await tester.pumpAndSettle();
      expect(find.text('Edit Lowongan'), findsOneWidget);
      expect(find.text('Hybrid'), findsOneWidget);
      final title = find.byKey(const Key('title'));
      expect(
        tester.widget<TextFormField>(title).controller!.text,
        'Flutter Intern job-1',
      );
      await tester.enterText(title, 'x');
      final submit = find.text('Simpan Perubahan');
      Future<void> save() async {
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await Scrollable.ensureVisible(tester.element(submit), alignment: 0.5);
        await tester.pumpAndSettle();
        await tester.tap(submit);
        await tester.pumpAndSettle();
      }

      await save();
      expect(find.text('Isi 3–150 karakter'), findsOneWidget);
      expect(repo.updates, isEmpty);
      await tester.ensureVisible(title);
      await tester.enterText(title, 'Flutter Engineer Intern');
      repo.mutationError = const ValidationException(
        message: 'Perubahan ditolak',
      );
      await save();
      expect(find.text('Perubahan ditolak'), findsOneWidget);
      expect(
        tester.widget<TextFormField>(title).controller!.text,
        'Flutter Engineer Intern',
      );
      repo.mutationError = null;
      await save();
      expect(repo.updates.last.$1, 'job-1');
      expect(repo.updates.last.$3, 'test');
      expect(repo.creates, isEmpty);
      expect(repo.statusChanges, isEmpty);
      expect(find.text('Flutter Engineer Intern'), findsOneWidget);
      expect(find.text('Buka Kembali'), findsOneWidget);
      expect(find.text('1 lowongan aktif'), findsOneWidget);
    },
  );

  testWidgets(
    'delete requires confirmation; server rejection leaves the vacancy visible',
    (tester) async {
      final repo = FakeJobsRepository();
      await mount(tester, repo);
      await tester.pumpAndSettle();
      Future<void> openDelete() async {
        final delete = find.text('Hapus');
        await tester.ensureVisible(delete);
        await tester.tap(delete);
        await tester.pumpAndSettle();
        expect(
          find.textContaining('riwayat lamarannya akan dihapus permanen'),
          findsOneWidget,
        );
      }

      await openDelete();
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(repo.deletes, isEmpty);
      await openDelete();
      repo.mutationError = const ValidationException(
        message: 'Lowongan masih memiliki pelamar aktif',
      );
      await tester.tap(find.text('Hapus Lowongan'));
      await tester.pumpAndSettle();
      expect(repo.deletes, [('job-1', 'test')]);
      expect(
        find.text('Lowongan masih memiliki pelamar aktif'),
        findsOneWidget,
      );
      expect(find.text('Flutter Intern job-1'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await openDelete();
      repo.mutationError = null;
      await tester.tap(find.text('Hapus Lowongan'));
      await tester.pumpAndSettle();
      expect(repo.deletes, [('job-1', 'test'), ('job-1', 'test')]);
      expect(find.text('Flutter Intern job-1'), findsNothing);
      expect(find.text('0 lowongan aktif'), findsOneWidget);
    },
  );

  testWidgets('jobs reject missing session', (tester) async {
    final repo = FakeJobsRepository();
    await mount(tester, repo, signedIn: false);
    await tester.pumpAndSettle();
    expect(repo.listCalls, 0);
    expect(find.text('Flutter Intern job-1'), findsNothing);
  });
}
