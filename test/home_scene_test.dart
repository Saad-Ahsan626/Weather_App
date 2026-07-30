import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/core/utils/home_scene.dart';

void main() {
  group('homeSceneFor maps conditions to the right background', () {
    test('rain/drizzle/thunder → rainy scene with white ink', () {
      const rainy = [
        'Light rain',
        'Moderate rain',
        'Patchy light drizzle',
        'Light rain shower',
        'Thundery outbreaks possible',
      ];
      for (final c in rainy) {
        final s = homeSceneFor(c, true);
        expect(s.background, contains('rainy'), reason: c);
        expect(s.foreground, Colors.white, reason: c);
      }
    });

    test('snow/sleet/ice → snow scene (even with "shower")', () {
      const snowy = [
        'Light snow',
        'Blizzard',
        'Light sleet',
        'Ice pellets',
        'Blowing snow',
        'Light sleet showers',
      ];
      for (final c in snowy) {
        expect(homeSceneFor(c, false).background, contains('snow'), reason: c);
      }
    });

    test('fog/mist → foggy scene with dark ink', () {
      for (final c in ['Fog', 'Mist', 'Freezing fog']) {
        final s = homeSceneFor(c, true);
        expect(s.background, contains('foggy'), reason: c);
        expect(s.foreground, const Color(0xFF20224A), reason: c);
      }
    });

    test('smoke/haze/smog/dust → smoky scene with dark ink (not foggy)', () {
      for (final c in ['Haze', 'Smoke', 'Smog', 'Blowing dust']) {
        final s = homeSceneFor(c, true);
        expect(s.background, contains('smoky'), reason: c);
        expect(s.background, isNot(contains('foggy')), reason: c);
        expect(s.foreground, const Color(0xFF20224A), reason: c);
      }
    });

    test('only genuinely clear/sunny days get the sunny scene', () {
      expect(homeSceneFor('Sunny', true).background, contains('sunny'));
      expect(homeSceneFor('Clear', true).background, contains('sunny'));
    });

    test('cloud/overcast uses the cloudy scene, day vs night variant', () {
      for (final c in ['Partly cloudy', 'Cloudy', 'Overcast']) {
        final day = homeSceneFor(c, true);
        expect(day.background, contains('cloudy_day'), reason: '$c (day)');
        expect(day.foreground, const Color(0xFF20224A), reason: '$c ink day');

        final night = homeSceneFor(c, false);
        expect(
          night.background,
          contains('cloudy_night'),
          reason: '$c (night)',
        );
        expect(night.foreground, Colors.white, reason: '$c ink night');
      }
    });

    test('genuinely clear skies: sunny by day, night after dark', () {
      expect(homeSceneFor('Clear', false).background, contains('night'));
      expect(homeSceneFor('Sunny', true).background, contains('sunny'));
    });

    test('bright skies get dark ink, dark skies get white ink', () {
      expect(homeSceneFor('Sunny', true).foreground, const Color(0xFF20224A));
      expect(homeSceneFor('Clear', false).foreground, Colors.white);
    });
  });
}
