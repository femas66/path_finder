import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:path_finder/app/router.dart';
import 'package:path_finder/core/errors/app_exception.dart';
import 'package:path_finder/features/story/domain/entities/user_story.dart';
import 'package:path_finder/features/story/domain/story_repository.dart';
import 'package:path_finder/features/story/presentation/pages/story_page.dart';
import 'package:path_finder/features/story/presentation/providers/story_providers.dart';
import 'package:path_finder/features/story/presentation/widgets/story_input_field.dart';

class _FakeStoryRepository implements StoryRepository {
  _FakeStoryRepository({
    this.shouldFail = false,
    this.savedStory,
    this.loadFails = false,
  });

  bool shouldFail;
  bool loadFails;
  final UserStory? savedStory;
  String? updatedId;

  @override
  Future<UserStory?> currentStory() async {
    if (loadFails) {
      throw const NetworkException(message: 'Gagal memuat cerita.');
    }
    return savedStory;
  }

  String? lastContent;
  int submitCount = 0;

  @override
  Future<UserStory> submitStory({
    required String content,
    String? storyId,
  }) async {
    updatedId = storyId;
    submitCount++;
    lastContent = content;

    if (shouldFail) {
      throw const NetworkException(
        message: 'Gagal terhubung ke backend. Pastikan server backend aktif.',
      );
    }

    return UserStory(
      id: 'story_test_1',
      content: content,
      wordCount: content.split(RegExp(r'\s+')).length,
      analysisStatus: 'processing',
      createdAt: DateTime(2026, 11, 18),
    );
  }
}

Widget _buildApp(_FakeStoryRepository repository) {
  final router = GoRouter(
    initialLocation: AppRoutePaths.story,
    routes: [
      GoRoute(
        path: AppRoutePaths.story,
        builder: (context, state) => const StoryPage(),
      ),
      GoRoute(
        path: AppRoutePaths.recommendationProcessing,
        builder: (context, state) =>
            const Scaffold(body: Text('Processing Screen')),
      ),
      GoRoute(
        path: AppRoutePaths.dashboard,
        builder: (context, state) =>
            const Scaffold(body: Text('Dashboard Screen')),
      ),
    ],
  );

  return ProviderScope(
    overrides: [storyRepositoryProvider.overrideWithValue(repository)],
    child: MaterialApp.router(routerConfig: router),
  );
}

/// Memakai permukaan uji yang tinggi agar seluruh isi form satu halaman
/// ter-render tanpa perlu scroll manual di setiap test.
Future<void> _pumpStoryPage(
  WidgetTester tester,
  _FakeStoryRepository repository,
) async {
  await tester.binding.setSurfaceSize(const Size(1200, 2600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(_buildApp(repository));
  await tester.pumpAndSettle();
}

String _validStory() => 'a' * (StoryInputField.minStoryLength + 10);

void main() {
  group('StoryPage Widget Tests', () {
    for (final edit in [false, true]) {
      testWidgets('loads saved story; writes only if edited: $edit', (
        tester,
      ) async {
        final repository = _FakeStoryRepository(
          savedStory: UserStory(id: 'saved-id', content: _validStory()),
        );
        await _pumpStoryPage(tester, repository);
        expect(
          tester
              .widget<EditableText>(find.byType(EditableText))
              .controller
              .text,
          _validStory(),
        );
        if (edit) {
          await tester.enterText(
            find.byType(TextFormField),
            '${_validStory()} perubahan',
          );
        }
        await tester.tap(find.text('Analisis Ceritaku'));
        await tester.pumpAndSettle();
        expect(find.text('Processing Screen'), findsOneWidget);
        expect(repository.submitCount, edit ? 1 : 0);
        expect(repository.updatedId, edit ? 'saved-id' : null);
      });
    }

    testWidgets('failed load requires retry before enabling writes', (
      tester,
    ) async {
      final repository = _FakeStoryRepository(loadFails: true);
      await _pumpStoryPage(tester, repository);
      expect(find.text('Gagal memuat cerita.'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
      repository.loadFails = false;
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();
      expect(find.byType(TextFormField), findsOneWidget);
      expect(repository.submitCount, 0);
    });

    test('length checks Unicode and Go storage escaping', () {
      expect(StoryInputField.validate('🧑' * 25), isNotNull);
      expect(StoryInputField.validate('🧑' * 50), isNull);
      expect(StoryInputField.validate('&' * 401), isNotNull);
    });
    testWidgets('renders single page form with textarea and submit button', (
      tester,
    ) async {
      await _pumpStoryPage(tester, _FakeStoryRepository());

      expect(find.text('Cerita Diri'), findsOneWidget);
      expect(find.text('Ceritakan dirimu'), findsOneWidget);
      expect(
        find.text('Agar hasilnya lebih akurat, ceritakan:'),
        findsOneWidget,
      );
      expect(find.text('Cerita kamu'), findsOneWidget);
      expect(find.byType(StoryInputField), findsOneWidget);
      expect(find.text('Analisis Ceritaku'), findsOneWidget);
      expect(find.text('Nanti saja'), findsOneWidget);
    });

    testWidgets('native keyboard paste replaces the selected story text', (
      tester,
    ) async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.getData') return {'text': 'OK'};
        if (call.method == 'Clipboard.hasStrings') return {'value': true};
        return null;
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      });
      await _pumpStoryPage(tester, _FakeStoryRepository());
      expect(find.text('Tempel teks'), findsNothing);

      await tester.enterText(find.byType(TextFormField), 'ABC DEF GHI');
      final editable = tester.widget<EditableText>(find.byType(EditableText));
      editable.controller.selection = const TextSelection(
        baseOffset: 7,
        extentOffset: 4,
      );
      await tester.pump();
      await tester.sendKeyDownEvent(
        LogicalKeyboardKey.controlLeft,
        platform: 'linux',
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.keyV, platform: 'linux');
      await tester.sendKeyUpEvent(
        LogicalKeyboardKey.controlLeft,
        platform: 'linux',
      );
      await tester.pumpAndSettle();
      expect(editable.controller.text, 'ABC OK GHI');
    }, variant: const TargetPlatformVariant({TargetPlatform.linux}));

    testWidgets('shows validation error when submitted empty', (tester) async {
      final repository = _FakeStoryRepository();
      await _pumpStoryPage(tester, repository);

      await tester.tap(find.text('Analisis Ceritaku'));
      await tester.pumpAndSettle();

      expect(find.text('Cerita tidak boleh kosong'), findsOneWidget);
      expect(repository.submitCount, equals(0));
    });

    testWidgets('shows validation error when story is too short', (
      tester,
    ) async {
      final repository = _FakeStoryRepository();
      await _pumpStoryPage(tester, repository);

      await tester.enterText(find.byType(TextFormField), 'Terlalu pendek');
      await tester.tap(find.text('Analisis Ceritaku'));
      await tester.pumpAndSettle();

      expect(find.textContaining('minimal 50 karakter'), findsWidgets);
      expect(repository.submitCount, equals(0));
    });

    testWidgets('submits story and navigates to ML processing page', (
      tester,
    ) async {
      final repository = _FakeStoryRepository();
      await _pumpStoryPage(tester, repository);

      await tester.enterText(find.byType(TextFormField), _validStory());
      await tester.tap(find.text('Analisis Ceritaku'));
      await tester.pumpAndSettle();

      expect(repository.submitCount, equals(1));
      expect(repository.lastContent, equals(_validStory()));
      expect(find.text('Processing Screen'), findsOneWidget);
    });

    testWidgets('shows error SnackBar when backend rejects the story', (
      tester,
    ) async {
      final repository = _FakeStoryRepository(shouldFail: true);
      await _pumpStoryPage(tester, repository);

      await tester.enterText(find.byType(TextFormField), _validStory());
      await tester.tap(find.text('Analisis Ceritaku'));
      await tester.pumpAndSettle();

      expect(
        find.text('Gagal terhubung ke backend. Pastikan server backend aktif.'),
        findsOneWidget,
      );
      expect(find.text('Processing Screen'), findsNothing);
    });

    testWidgets('skip button goes to dashboard without submitting', (
      tester,
    ) async {
      final repository = _FakeStoryRepository();
      await _pumpStoryPage(tester, repository);

      await tester.tap(find.text('Nanti saja'));
      await tester.pumpAndSettle();

      expect(find.text('Dashboard Screen'), findsOneWidget);
      expect(repository.submitCount, equals(0));
    });

    testWidgets('character counter updates while typing', (tester) async {
      await _pumpStoryPage(tester, _FakeStoryRepository());

      expect(find.text('0/${StoryInputField.maxStoryLength}'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'Halo');
      await tester.pump();

      expect(find.text('4/${StoryInputField.maxStoryLength}'), findsOneWidget);
    });
  });
}
