import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_finder/features/recommendation/presentation/widgets/ml_processing_view.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('waiting remains indeterminate until the response', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const MlProcessingView()));
    await tester.pump(const Duration(seconds: 60));
    final indicator = tester.widget<CircularProgressIndicator>(
      find.byType(CircularProgressIndicator),
    );
    expect(indicator.value, isNull);
    expect(find.text('Analisis selesai'), findsNothing);
    expect(find.text('Kembali ke Beranda'), findsNothing);

    await tester.pumpWidget(_wrap(const MlProcessingView(isCompleted: true)));
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Analisis selesai'), findsOneWidget);
  });

  testWidgets('leaving is available at 320px and 200% text scale', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 480));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var left = false;
    await tester.pumpWidget(
      _wrap(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: MlProcessingView(onLeave: () => left = true),
        ),
      ),
    );
    final button = find.text('Kembali ke Beranda');
    await tester.ensureVisible(button);
    await tester.tap(button);
    expect(left, isTrue);
    expect(tester.takeException(), isNull);
  });
}
