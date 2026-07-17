import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/core/utils/room_thermal_model.dart';
import 'package:weather_app/presentation/screens/onboarding_screen.dart';

/// The onboarding tour promises to fit every slide on one screen — no
/// scrolling, no RenderFlex overflow — on any phone. These tests walk all four
/// slides across a matrix of real device sizes and text scales; any overflow
/// surfaces as a test failure (layout exceptions fail the test automatically,
/// and [WidgetTester.takeException] is asserted null after every pump).
void main() {
  // width x height in logical pixels.
  const List<Size> sizes = [
    Size(320, 480), // tiny legacy Android
    Size(320, 568), // iPhone SE 1st gen
    Size(360, 640), // compact Android
    Size(375, 667), // iPhone 8
    Size(360, 720), // mid Android
    Size(375, 812), // iPhone X/13 mini
    Size(393, 873), // Pixel 7
    Size(412, 915), // Pixel 7 Pro
    Size(430, 932), // iPhone 15 Pro Max
  ];

  const List<double> textScales = [1.0, 1.3, 2.0];

  const List<String> slideMarkers = [
    'Live Weather', // slide 1 feature
    'Local & Accurate', // slide 2 feature
    'Energy Smart', // slide 3 feature
    'Multiple Cities', // slide 4 feature
  ];

  // A fresh Key per pump: without it, re-pumping the same widget tree reuses
  // the previous screen's state (PageController page, current index), so each
  // size/scale combination would start on whatever page the last one ended on.
  Future<void> pumpOnboarding(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: OnboardingScreen(
          key: UniqueKey(),
          outdoor: const OutdoorConditions(currentTemp: 24),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('all slides fit without overflow on every size and text scale', (
    tester,
  ) async {
    // 0 = bezel devices; 48 = tall status bar / notch inset.
    const List<double> statusBarHeights = [0.0, 48.0];

    for (final Size size in sizes) {
      for (final double scale in textScales) {
        for (final double statusBar in statusBarHeights) {
          tester.view.devicePixelRatio = 1.0;
          tester.view.physicalSize = size;
          tester.view.padding = FakeViewPadding(top: statusBar);
          tester.platformDispatcher.textScaleFactorTestValue = scale;

          await pumpOnboarding(tester);

          for (int page = 0; page < slideMarkers.length; page++) {
            final String context =
                'size=$size scale=$scale statusBar=$statusBar '
                'page=${page + 1}';
            expect(tester.takeException(), isNull, reason: context);
            expect(
              find.text(slideMarkers[page]),
              findsOneWidget,
              reason: context,
            );

            // Advance with the real "Next" button — but never tap the final
            // CTA, which would write prefs and navigate away.
            if (page < slideMarkers.length - 1) {
              await tester.tap(find.text('Next'));
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull, reason: 'after $context');
            }
          }
        }
      }
    }

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    tester.view.resetPadding();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });

  testWidgets('last slide shows Get Started and hides Skip', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(360, 640);

    await pumpOnboarding(tester);
    for (int i = 0; i < 3; i++) {
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
    }

    expect(find.text('Get Started'), findsOneWidget);
    final Finder skipOpacity = find.ancestor(
      of: find.text('Skip'),
      matching: find.byType(AnimatedOpacity),
    );
    expect(tester.widget<AnimatedOpacity>(skipOpacity).opacity, 0.0);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
