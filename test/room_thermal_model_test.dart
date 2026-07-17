import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/core/utils/room_thermal_model.dart';

void main() {
  // A warm, mildly sunny day used as a shared baseline across several tests.
  const warmDay = OutdoorConditions(
    currentTemp: 30,
    highTemp: 32,
    lowTemp: 24,
    uvIndex: 6,
    windSpeedKph: 10,
  );

  group('BUG-003: AC and Heater must not produce the same result', () {
    test('AC cools and Heater idles when the room is already warm', () {
      final ac = RoomThermalModel.estimate(
        outdoor: warmDay,
        roomSize: RoomSize.medium,
        sunlight: SunlightExposure.shaded,
        system: ClimateSystem.airConditioner,
        targetTemp: 24,
      );
      final heater = RoomThermalModel.estimate(
        outdoor: warmDay,
        roomSize: RoomSize.medium,
        sunlight: SunlightExposure.shaded,
        system: ClimateSystem.heater,
        targetTemp: 24,
      );

      // Same target, same conditions -> the two systems must diverge.
      expect(ac.indoorTemp, lessThan(heater.indoorTemp));
      expect(heater.indoorTemp - ac.indoorTemp, greaterThan(1.0));
    });
  });

  group('Directional constraints', () {
    test('AC never warms the room above its natural temperature', () {
      final ac = RoomThermalModel.estimate(
        outdoor: warmDay,
        roomSize: RoomSize.medium,
        sunlight: SunlightExposure.directSun,
        system: ClimateSystem.airConditioner,
        targetTemp: 20,
      );
      expect(ac.indoorTemp, lessThanOrEqualTo(ac.naturalTemp));
    });

    test('AC does nothing when the room is already cooler than the target', () {
      const coldDay = OutdoorConditions(
        currentTemp: 10,
        highTemp: 12,
        lowTemp: 4,
        uvIndex: 2,
        windSpeedKph: 8,
      );
      final ac = RoomThermalModel.estimate(
        outdoor: coldDay,
        roomSize: RoomSize.medium,
        sunlight: SunlightExposure.shaded,
        system: ClimateSystem.airConditioner,
        targetTemp: 24,
      );
      expect(ac.steadyStateTemp, closeTo(ac.naturalTemp, 0.05));
      expect(ac.indoorTemp, closeTo(ac.naturalTemp, 0.05));
    });

    test('Heater never cools the room below its natural temperature', () {
      const hotDay = OutdoorConditions(
        currentTemp: 34,
        highTemp: 36,
        lowTemp: 26,
        uvIndex: 8,
        windSpeedKph: 6,
      );
      final heater = RoomThermalModel.estimate(
        outdoor: hotDay,
        roomSize: RoomSize.medium,
        sunlight: SunlightExposure.directSun,
        system: ClimateSystem.heater,
        targetTemp: 20,
      );
      expect(heater.indoorTemp, greaterThanOrEqualTo(heater.naturalTemp));
      // Room already hotter than the target -> heater idles.
      expect(heater.indoorTemp, closeTo(heater.naturalTemp, 0.05));
    });
  });

  group('BUG-004: "None" must give a realistic (not sky-high) indoor temp', () {
    test('a shaded room stays below the hot afternoon peak (thermal lag)', () {
      const hotAfternoon = OutdoorConditions(
        currentTemp: 38,
        highTemp: 40,
        lowTemp: 28,
        uvIndex: 9,
        windSpeedKph: 8,
      );
      final none = RoomThermalModel.estimate(
        outdoor: hotAfternoon,
        roomSize: RoomSize.medium,
        sunlight: SunlightExposure.shaded,
        system: ClimateSystem.none,
      );

      expect(none.indoorTemp, lessThan(hotAfternoon.currentTemp));
      expect(none.indoorTemp, greaterThan(hotAfternoon.lowTemp));
      // With no system, all three readings coincide.
      expect(none.indoorTemp, equals(none.naturalTemp));
      expect(none.indoorTemp, equals(none.steadyStateTemp));
    });
  });

  group('Transient behaviour', () {
    test('longer runtime moves the room closer to the steady state', () {
      const hotDay = OutdoorConditions(
        currentTemp: 40,
        highTemp: 42,
        lowTemp: 30,
        uvIndex: 10,
        windSpeedKph: 8,
      );
      final short = RoomThermalModel.estimate(
        outdoor: hotDay,
        roomSize: RoomSize.medium,
        sunlight: SunlightExposure.directSun,
        system: ClimateSystem.airConditioner,
        targetTemp: 22,
        runtimeMinutes: 30,
      );
      final long = RoomThermalModel.estimate(
        outdoor: hotDay,
        roomSize: RoomSize.medium,
        sunlight: SunlightExposure.directSun,
        system: ClimateSystem.airConditioner,
        targetTemp: 22,
        runtimeMinutes: 180,
      );

      // AC is cooling, so more runtime -> lower temp, bounded by the steady state.
      expect(long.indoorTemp, lessThan(short.indoorTemp));
      expect(long.indoorTemp, greaterThanOrEqualTo(long.steadyStateTemp - 0.05));
      expect(short.indoorTemp, lessThanOrEqualTo(short.naturalTemp));
    });
  });

  group('Robustness', () {
    test('falls back gracefully when the daily high/low are missing', () {
      const noRange = OutdoorConditions(currentTemp: 30); // high/low default 0
      final none = RoomThermalModel.estimate(
        outdoor: noRange,
        roomSize: RoomSize.medium,
        sunlight: SunlightExposure.shaded,
        system: ClimateSystem.none,
      );
      // Without a known swing the room sits near the current temp (plus a small
      // solar term), not at some degenerate value.
      expect(none.indoorTemp, closeTo(30, 2.0));
    });

    test('a smaller room cools faster than a large one under the same AC', () {
      const hotDay = OutdoorConditions(
        currentTemp: 38,
        highTemp: 40,
        lowTemp: 28,
        uvIndex: 9,
        windSpeedKph: 8,
      );
      final small = RoomThermalModel.estimate(
        outdoor: hotDay,
        roomSize: RoomSize.small,
        sunlight: SunlightExposure.shaded,
        system: ClimateSystem.airConditioner,
        targetTemp: 22,
        runtimeMinutes: 45,
      );
      final large = RoomThermalModel.estimate(
        outdoor: hotDay,
        roomSize: RoomSize.large,
        sunlight: SunlightExposure.shaded,
        system: ClimateSystem.airConditioner,
        targetTemp: 22,
        runtimeMinutes: 45,
      );
      expect(small.indoorTemp, lessThan(large.indoorTemp));
    });
  });

  group('Label mapping', () {
    test('maps UI strings to enums with safe defaults', () {
      expect(roomSizeFromLabel('Small'), RoomSize.small);
      expect(roomSizeFromLabel('Large'), RoomSize.large);
      expect(roomSizeFromLabel('anything else'), RoomSize.medium);

      expect(sunlightFromLabel('Direct Sun'), SunlightExposure.directSun);
      expect(sunlightFromLabel('Night'), SunlightExposure.night);
      expect(sunlightFromLabel('anything else'), SunlightExposure.shaded);

      expect(
        climateSystemFromLabel('Air Conditioner'),
        ClimateSystem.airConditioner,
      );
      expect(climateSystemFromLabel('Heater'), ClimateSystem.heater);
      expect(climateSystemFromLabel('anything else'), ClimateSystem.none);
    });
  });
}
