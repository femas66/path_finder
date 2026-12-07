import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_finder/features/auth/data/models/user_model.dart';
import 'package:path_finder/features/auth/domain/entities/auth_session.dart';
import 'package:path_finder/features/auth/presentation/providers/auth_controller.dart';
import 'package:path_finder/features/auth/presentation/providers/authenticated_client.dart';
import 'package:path_finder/features/company/presentation/pages/company_dashboard_page.dart';
import 'package:path_finder/features/company/presentation/providers/applicants_provider.dart';
import 'package:path_finder/features/company/presentation/providers/company_jobs_provider.dart';
import 'package:path_finder/features/company/presentation/providers/company_profile_provider.dart';
import 'package:path_finder/features/company/presentation/widgets/company_app_bar.dart';

import 'candidates_tab_test.dart' show FakeRepository, MitraAuth;
import 'company_jobs_test_support.dart';
import 'company_profile_test_support.dart';

class SwitchingAuth extends MitraAuth {
  void switchAccount() => state = AsyncData(
    AuthSession(
      token: 'other-token',
      user: UserModel.fromJson({
        ...profileJson,
        'id': '2',
        'name': 'Mitra Kedua',
      }).toEntity(),
    ),
  );
}

void main() {
  Future<ProviderContainer> mount(WidgetTester tester, Dio dio) async {
    final container = ProviderContainer.test(
      overrides: [
        authControllerProvider.overrideWith(SwitchingAuth.new),
        dioClientProvider.overrideWithValue(dio),
        companyJobsRepositoryProvider.overrideWithValue(FakeJobsRepository()),
        applicantsRepositoryProvider.overrideWithValue(FakeRepository()),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: CompanyDashboardPage(initialIndex: 3)),
      ),
    );
    return container;
  }

  final edit = find.byKey(const Key('edit_company_profile_button'));
  final save = find.byKey(const Key('save_company_profile_button'));
  Finder field(String key) => find.byKey(Key('company_${key}_field'));
  Future<void> scrollTo(WidgetTester tester, Finder target) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'GET, PATCH and refresh share server profile with header and auth',
    (tester) async {
      final requests = <RequestOptions>[];
      var server = {...profileJson};
      final container = await mount(
        tester,
        profileDio(
          respond: (request) async {
            requests.add(request);
            if (request.method == 'PATCH') {
              server = {
                ...server,
                ...request.data as Map<String, String>,
                'name': 'PT Nama Resmi',
              };
            }
            return server;
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(requests.single.method, 'GET');
      expect(
        tester.widget<CompanyAppBar>(find.byType(CompanyAppBar)).companyName,
        'PT Profil Server',
      );
      expect(find.text('Email Akun'), findsOneWidget);
      expect(find.textContaining('Terverifikasi'), findsNothing);
      expect(find.textContaining('NPWP'), findsNothing);
      await tester.tap(edit);
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextFormField>(field('industry')).controller!.text,
        'Teknologi',
      );
      await tester.enterText(field('name'), ' PT Nama Baru ');
      await scrollTo(tester, field('website'));
      await tester.enterText(field('website'), 'https://new.example.com');
      await scrollTo(tester, save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(requests.map((r) => r.method), ['GET', 'PATCH']);
      expect(requests.last.data, {
        'name': 'PT Nama Baru',
        'website': 'https://new.example.com',
      });
      expect(
        requests.every(
          (r) =>
              r.path == '/api/mitra/profile' &&
              r.headers['Authorization'] == 'Bearer test',
        ),
        isTrue,
      );
      expect(
        find.text('Profil perusahaan berhasil diperbarui'),
        findsOneWidget,
      );
      expect(
        tester.widget<CompanyAppBar>(find.byType(CompanyAppBar)).companyName,
        'PT Nama Resmi',
      );
      final user = container.read(authControllerProvider).requireValue!.user;
      expect(user.website, 'https://new.example.com');
      expect(
        UserModel.fromJson(UserModel.fromEntity(user).toJson()).toEntity(),
        user,
      );
      server['name'] = 'PT Dari Refresh';
      container.invalidate(companyProfileProvider);
      await tester.pumpAndSettle();
      expect(find.text('PT Dari Refresh'), findsNWidgets(2));
      expect(requests.map((r) => r.method), ['GET', 'PATCH', 'GET']);
    },
  );

  testWidgets(
    'GET retry; validation, pending save and 400 keep draft at 200% scale',
    (tester) async {
      tester.view.physicalSize = const Size(320, 600);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      var reads = 0, writes = 0;
      final response = Completer<Map<String, dynamic>>();
      late RequestOptions patch;
      await mount(
        tester,
        profileDio(
          respond: (request) async {
            if (request.method == 'GET') {
              if (++reads == 1) throw profileFailure(request, 503, 'Offline');
              return profileJson;
            }
            writes++;
            patch = request;
            return response.future;
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(edit, findsNothing);
      await tester.drag(find.byType(ListView), const Offset(0, -320));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(edit);
      await tester.tap(edit);
      await tester.pumpAndSettle();
      await tester.enterText(field('name'), '  ');
      await scrollTo(tester, save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(writes, 0);
      await scrollTo(tester, field('name'));
      expect(
        find.text('Nilai tersimpan tidak bisa dikosongkan'),
        findsOneWidget,
      );
      await tester.enterText(field('name'), 'PT Draft');
      await scrollTo(tester, save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(writes, 1);
      expect(tester.widget<FilledButton>(save).onPressed, isNull);
      response.completeError(
        profileFailure(patch, 400, 'Pesan validasi server'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pesan validasi server'), findsOneWidget);
      expect(find.text('Profil perusahaan berhasil diperbarui'), findsNothing);
      await scrollTo(tester, field('name'));
      expect(
        tester.widget<TextFormField>(field('name')).controller!.text,
        'PT Draft',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('invalid HTTP URL and unchanged form do not send PATCH', (
    tester,
  ) async {
    final calls = <String>[];
    await mount(
      tester,
      profileDio(
        respond: (request) async {
          calls.add(request.method);
          return profileJson;
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(edit);
    await tester.pumpAndSettle();
    await scrollTo(tester, field('profile_picture'));
    await tester.enterText(field('profile_picture'), 'file:///logo.png');
    await scrollTo(tester, save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(
      find.text('Masukkan URL http:// atau https:// yang valid'),
      findsOneWidget,
    );
    expect(calls, ['GET']);
    await scrollTo(tester, field('profile_picture'));
    await tester.enterText(
      field('profile_picture'),
      profileJson['profile_picture'] as String,
    );
    await scrollTo(tester, save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(calls, ['GET']);
    expect(save, findsNothing);
    expect(find.text('Profil perusahaan berhasil diperbarui'), findsNothing);
  });

  testWidgets('late old-session GET cannot replace a different mitra profile', (
    tester,
  ) async {
    final old = Completer<Map<String, dynamic>>();
    final container = await mount(
      tester,
      profileDio(
        respond: (request) async {
          if (request.headers['Authorization'] == 'Bearer test') {
            return old.future;
          }
          return {...profileJson, 'id': '2', 'name': 'PT Akun Kedua'};
        },
      ),
    );
    await tester.pump();
    (container.read(authControllerProvider.notifier) as SwitchingAuth)
        .switchAccount();
    await tester.pumpAndSettle();
    old.complete(profileJson);
    await tester.pumpAndSettle();
    expect(find.text('PT Profil Server'), findsNothing);
    expect(find.text('PT Akun Kedua'), findsNWidgets(2));
  });
}
