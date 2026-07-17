// Smoke tests for shared widgets. The default `flutter create` counter test
// was removed — this app has no counter screen.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/presentation/widgets/primary_button.dart';

void main() {
  testWidgets('PrimaryButton shows its label and fires onPressed', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PrimaryButton(
            label: 'Calculate',
            icon: Icons.thermostat_auto_rounded,
            onPressed: () => taps++,
          ),
        ),
      ),
    );

    expect(find.text('Calculate'), findsOneWidget);

    await tester.tap(find.byType(PrimaryButton));
    await tester.pump();
    expect(taps, 1);
  });

  testWidgets('PrimaryButton is inert when onPressed is null', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PrimaryButton(label: 'Disabled', onPressed: null),
        ),
      ),
    );

    expect(find.text('Disabled'), findsOneWidget);
    // Tapping a disabled button must not throw.
    await tester.tap(find.byType(PrimaryButton));
    await tester.pump();
  });
}
