// The room screen used to print raw Celsius regardless of the °C/°F setting,
// so the home screen and this screen disagreed for the same moment.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:weather_app/core/utils/room_thermal_model.dart';
import 'package:weather_app/presentation/screens/room_temp_screen.dart';

Future<void> _pump(WidgetTester tester, String unit) async {
  SharedPreferences.setMockInitialValues({'temp_unit': unit});
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = const Size(400, 900);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    const ProviderScope(
      child: MaterialApp(
        home: RoomTempScreen(
          outdoor: OutdoorConditions(
            currentTemp: 20, // 68°F
            highTemp: 25, // 77°F
            lowTemp: 15, // 59°F
          ),
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('outdoor conditions follow the Celsius setting', (tester) async {
    await _pump(tester, 'celsius');
    expect(find.text('20°'), findsOneWidget);
    expect(find.textContaining('H:25°'), findsOneWidget);
  });

  testWidgets('outdoor conditions follow the Fahrenheit setting', (
    tester,
  ) async {
    await _pump(tester, 'fahrenheit');
    expect(find.text('68°'), findsOneWidget);
    expect(find.textContaining('H:77°'), findsOneWidget);
    expect(find.textContaining('L:59°'), findsOneWidget);
    // The Celsius figures must not appear anywhere on screen.
    expect(find.text('20°'), findsNothing);
  });
}
