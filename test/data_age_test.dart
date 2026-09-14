import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/core/utils/data_age.dart';

void main() {
  final now = DateTime(2026, 9, 11, 12);

  test('formats each age bucket', () {
    expect(formatDataAge(now, now: now), 'just now');
    expect(
      formatDataAge(now.subtract(const Duration(seconds: 59)), now: now),
      'just now',
    );
    expect(
      formatDataAge(now.subtract(const Duration(minutes: 5)), now: now),
      '5m ago',
    );
    expect(
      formatDataAge(now.subtract(const Duration(hours: 3)), now: now),
      '3h ago',
    );
    expect(
      formatDataAge(now.subtract(const Duration(days: 2)), now: now),
      '2d ago',
    );
  });

  test('a future timestamp reads as just now', () {
    expect(
      formatDataAge(now.add(const Duration(hours: 1)), now: now),
      'just now',
    );
  });
}
