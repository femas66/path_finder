import 'dart:async';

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
  _FakeStoryRepository({this.shouldFail = false});

  bool shouldFail;
  String? lastContent;
  int submitCount = 0;

  @override
  Future<UserStory> submitStory({required String content}) async {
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

void _mockClipboard(FutureOr<Object?> Function() read) {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'Clipboard.getData') {
      expect(call.arguments, Clipboard.kTextPlain);
      return await read();
    }
    if (call.method == 'Clipboard.hasStrings') return {'value': true};
    return null;
  });
  addTearDown(() {
    messenger.setMockMethodCallHandler(SystemChannels.platform, null);
  });
}

void main() {
  group('StoryPage Widget Tests', () {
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

    testWidgets('explicit paste is accessible and submits the limited story', (
      tester,
    ) async {
      var reads = 0;
      _mockClipboard(() {
        reads++;
        return {'text': 'a' * (StoryInputField.maxStoryLength + 1)};
      });
      final repository = _FakeStoryRepository();
      await _pumpStoryPage(tester, repository);
      expect(reads, 0);

      final paste = find.widgetWithText(TextButton, 'Tempel teks');
      expect(
        tester.getSemantics(paste),
        matchesSemantics(
          label: 'Tempel teks',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      expect(tester.getSize(paste).height, greaterThanOrEqualTo(48));
      await tester.tap(paste);
      await tester.pumpAndSettle();
      expect(reads, 1);
      expect(find.text('2000/2000'), findsOneWidget);

      await tester.tap(find.text('Analisis Ceritaku'));
      await tester.pumpAndSettle();
      expect(repository.lastContent, 'a' * StoryInputField.maxStoryLength);
      expect(find.text('Processing Screen'), findsOneWidget);
    });

    testWidgets(
      'explicit paste replaces selection; keyboard paste still works',
      (tester) async {
        final controller = TextEditingController(text: 'ABC DEF GHI');
        addTearDown(controller.dispose);
        final changes = <String>[];
        _mockClipboard(() => {'text': 'OK'});
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StoryInputField(
                controller: controller,
                onChanged: changes.add,
              ),
            ),
          ),
        );
        await tester.tap(find.byType(TextFormField));
        await tester.pump();
        controller.selection = const TextSelection(
          baseOffset: 7,
          extentOffset: 4,
        );
        await tester.pump();
        await tester.tap(find.text('Tempel teks'));
        await tester.pumpAndSettle();
        expect(controller.text, 'ABC OK GHI');
        expect(controller.selection, const TextSelection.collapsed(offset: 6));
        expect(changes, ['ABC OK GHI']);

        final editable = tester.widget<EditableText>(find.byType(EditableText));
        editable.focusNode.requestFocus();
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
        expect(controller.text, 'ABC OKOK GHI');
        expect(changes, ['ABC OK GHI', 'ABC OKOK GHI']);
      },
      variant: const TargetPlatformVariant({TargetPlatform.linux}),
    );

    testWidgets('empty or denied clipboard leaves the draft unchanged', (
      tester,
    ) async {
      final controller = TextEditingController(text: 'Draft');
      addTearDown(controller.dispose);
      var reads = 0;
      _mockClipboard(
        () => switch (reads++) {
          0 => null,
          1 => {'text': ''},
          _ => throw PlatformException(code: 'denied'),
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: StoryInputField(controller: controller)),
        ),
      );
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.text('Tempel teks'));
        await tester.pumpAndSettle();
        expect(controller.text, 'Draft');
        expect(
          find.textContaining('Tidak ada teks yang bisa ditempel'),
          findsOneWidget,
        );
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
      }
      expect(reads, 3);
    }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

    testWidgets(
      'disabled paste does not read or apply pending clipboard data',
      (tester) async {
        final controller = TextEditingController(text: 'Draft');
        addTearDown(controller.dispose);
        final pending = Completer<Object?>();
        var reads = 0;
        _mockClipboard(() {
          reads++;
          return pending.future;
        });
        Widget app({required bool enabled}) => MaterialApp(
          home: Scaffold(
            body: StoryInputField(controller: controller, enabled: enabled),
          ),
        );
        final button = find.widgetWithText(TextButton, 'Tempel teks');
        await tester.pumpWidget(app(enabled: false));
        expect(tester.widget<TextButton>(button).onPressed, isNull);
        await tester.tap(button);
        expect(reads, 0);

        await tester.pumpWidget(app(enabled: true));
        await tester.tap(button);
        await tester.pump();
        expect(reads, 1);
        expect(tester.widget<TextButton>(button).onPressed, isNull);
        await tester.pumpWidget(app(enabled: false));
        pending.complete({'text': 'ignored'});
        await tester.pumpAndSettle();
        expect(controller.text, 'Draft');
      },
    );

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
