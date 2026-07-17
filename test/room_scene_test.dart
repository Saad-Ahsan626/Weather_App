import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/core/utils/room_scene.dart';

void main() {
  group('roomSceneFor maps conditions to the right room-temp scene', () {
    test('rain → rainy.jpeg, dark scene with white ink', () {
      final s = roomSceneFor('Light rain', false);
      expect(s.background, contains('rainy'));
      expect(s.isLight, isFalse);
      expect(s.ink, Colors.white);
    });

    test('snow/sleet → snow.jpeg (dark)', () {
      expect(roomSceneFor('Blizzard', false).background, contains('snow'));
      expect(roomSceneFor('Light sleet', true).background, contains('snow'));
    });

    test('fog → foggy.jpeg, light scene with dark ink', () {
      final s = roomSceneFor('Fog', true);
      expect(s.background, contains('foggy'));
      expect(s.isLight, isTrue);
      expect(s.ink, const Color(0xFF20224A));
    });

    test('clear/sunny day → day.jpeg (light)', () {
      final s = roomSceneFor('Sunny', true);
      expect(s.background, contains('day'));
      expect(s.isLight, isTrue);
    });

    test('cloud/overcast → rainy (day and night); clear at night → night', () {
      expect(roomSceneFor('Partly cloudy', true).background, contains('rainy'));
      expect(roomSceneFor('Overcast', false).background, contains('rainy'));
      expect(roomSceneFor('Clear', false).background, contains('night'));
    });
  });
}
