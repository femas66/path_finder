import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_finder/app/app.dart';

import 'package:path_finder/features/auth/domain/entities/auth_session.dart';
import 'package:path_finder/features/auth/presentation/providers/auth_controller.dart';

class _RestoringAuth extends AuthController {
  final restored = Completer<AuthSession?>();

  @override
  Future<AuthSession?> build() => restored.future;
}

void main() {
  testWidgets('App shows splash while session restores', (
    WidgetTester tester,
  ) async {
    final auth = _RestoringAuth();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authControllerProvider.overrideWith(() => auth)],
        child: const App(),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('PathFinder'), findsOneWidget);
    expect(find.text('Discover Your IT Career Path'), findsOneWidget);
  });
}
