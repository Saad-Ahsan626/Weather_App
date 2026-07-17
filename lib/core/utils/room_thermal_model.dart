import 'dart:math' as math;

/// Physical size of the room. Drives thermal mass (how much the interior lags
/// the outdoor swing) and how effective a fixed HVAC unit is.
enum RoomSize { small, medium, large }

/// How much sun the room's windows receive right now.
enum SunlightExposure { directSun, shaded, night }

/// The active heating/cooling appliance, if any.
enum ClimateSystem { airConditioner, heater, none }

/// Snapshot of the outdoor weather used to drive the room thermal model.
/// [highTemp]/[lowTemp] describe the day's range and let the model account for
/// thermal lag; they may be 0 when unavailable, in which case the model falls
/// back to [currentTemp].
class OutdoorConditions {
  final double currentTemp;
  final double highTemp;
  final double lowTemp;
  final double uvIndex;
  final double windSpeedKph;

  const OutdoorConditions({
    required this.currentTemp,
    this.highTemp = 0,
    this.lowTemp = 0,
    this.uvIndex = 0,
    this.windSpeedKph = 0,
  });
}

/// Result of a room temperature estimate. Besides the headline [indoorTemp] it
/// exposes the intermediate values so the UI (or tests) can explain the number:
/// what the room would sit at with no HVAC, and the asymptote the HVAC is
/// driving toward.
class RoomTempEstimate {
  /// Best estimate of the current indoor temperature (°C).
  final double indoorTemp;

  /// Temperature the room settles at with no heating/cooling (°C).
  final double naturalTemp;

  /// Temperature the active HVAC system would eventually hold (°C). Equal to
  /// [naturalTemp] when no system is running.
  final double steadyStateTemp;

  const RoomTempEstimate({
    required this.indoorTemp,
    required this.naturalTemp,
    required this.steadyStateTemp,
  });
}

/// A lightweight, physically motivated model of indoor air temperature.
///
/// It is a reduced ("degree-based") lumped-capacitance RC model: every
/// parameter is expressed directly in °C or minutes so the numbers stay
/// interpretable and defensible instead of relying on opaque tuning constants.
/// The estimate is built in three steps:
///
///  1. **Thermal lag** — the interior is driven by a damped version of the
///     outdoor daily cycle, not the instantaneous reading, so a room stays
///     cooler than the afternoon peak and warmer than the pre-dawn low.
///  2. **Solar / radiative offset** — a steady rise (or fall, at night) that
///     scales with how sunny it actually is (UV) and how much wind flushes the
///     trapped heat out.
///  3. **HVAC** — a directional, capacity-limited system that pulls the room
///     from its natural temperature toward the target over the elapsed runtime.
class RoomThermalModel {
  const RoomThermalModel._();

  static RoomTempEstimate estimate({
    required OutdoorConditions outdoor,
    required RoomSize roomSize,
    required SunlightExposure sunlight,
    required ClimateSystem system,
    double targetTemp = 24.0,
    double runtimeMinutes = 60.0,
  }) {
    // --- 1. Environmental driving temperature (thermal lag) ------------------
    // The room's thermal mass damps the outdoor swing toward the daily mean.
    // Only a fraction of the deviation from the mean penetrates to the
    // interior; heavier (larger) rooms let through less.
    final double dailyMean = _dailyMean(outdoor);
    final double swingPenetration = switch (roomSize) {
      RoomSize.small => 0.45,
      RoomSize.medium => 0.35,
      RoomSize.large => 0.25,
    };
    final double envTemp =
        dailyMean + (outdoor.currentTemp - dailyMean) * swingPenetration;

    // --- 2. Solar / radiative offset ----------------------------------------
    double solarRise = switch (sunlight) {
      SunlightExposure.directSun => 2.5,
      SunlightExposure.shaded => 0.3,
      SunlightExposure.night => -1.5, // radiative cooling to the night sky
    };
    if (sunlight != SunlightExposure.night) {
      // Scale daytime gain by how strong the sun actually is (UV as a proxy):
      // an overcast day (low/zero UV) adds little heat. The floor is small so a
      // truly sunless sky contributes almost nothing rather than a phantom rise.
      final double intensity = (outdoor.uvIndex / 6.0).clamp(0.1, 1.15);
      solarRise *= intensity;

      // Wind flushes trapped solar heat out of the envelope, reducing the gain.
      final double windFactor = (1.0 - outdoor.windSpeedKph / 60.0).clamp(
        0.6,
        1.0,
      );
      solarRise *= windFactor;
    } else {
      // Deliberate modeling choice: the night offset is negative (the interior
      // sheds the day's heat). This model estimates *indoor air*, which at night
      // is typically warmer than the outside air, so more wind means more
      // convective/infiltration heat loss from the building — cooling the room
      // further. Hence wind grows the magnitude of the negative offset. (This is
      // the opposite of the daytime branch, where wind flushes out trapped solar
      // gain and thus *reduces* a positive offset.)
      final double windBoost = (1.0 + outdoor.windSpeedKph / 60.0).clamp(
        1.0,
        1.4,
      );
      solarRise *= windBoost;
    }

    final double naturalTemp = envTemp + solarRise;

    // --- 3. HVAC ------------------------------------------------------------
    if (system == ClimateSystem.none) {
      final double t = _round(naturalTemp);
      return RoomTempEstimate(
        indoorTemp: t,
        naturalTemp: t,
        steadyStateTemp: t,
      );
    }

    // Largest temperature offset the appliance can hold against the load,
    // de-rated for bigger rooms (same unit working a larger space).
    final double sizeDerate = switch (roomSize) {
      RoomSize.small => 1.15,
      RoomSize.medium => 1.0,
      RoomSize.large => 0.75,
    };

    final double steadyState;
    if (system == ClimateSystem.airConditioner) {
      // An air conditioner can only COOL: it pulls the room down toward the
      // target (but no colder), and does nothing if the room is already cool
      // enough.
      const double coolCapacity = 15.0;
      final double coldestReachable = naturalTemp - coolCapacity * sizeDerate;
      steadyState = math.min(
        naturalTemp,
        math.max(targetTemp, coldestReachable),
      );
    } else {
      // A heater can only HEAT: it raises the room toward the target (but no
      // hotter), and does nothing if the room is already warm enough.
      const double heatCapacity = 20.0;
      final double hottestReachable = naturalTemp + heatCapacity * sizeDerate;
      steadyState = math.max(
        naturalTemp,
        math.min(targetTemp, hottestReachable),
      );
    }

    // Transient: the room starts at its natural temperature when the system is
    // switched on and approaches the steady state exponentially. Smaller rooms
    // respond faster (shorter time constant).
    final double tau = switch (roomSize) {
      RoomSize.small => 30.0,
      RoomSize.medium => 45.0,
      RoomSize.large => 70.0,
    };
    final double runtime = math.max(0.0, runtimeMinutes);
    final double indoor =
        steadyState + (naturalTemp - steadyState) * math.exp(-runtime / tau);

    return RoomTempEstimate(
      indoorTemp: _round(indoor),
      naturalTemp: _round(naturalTemp),
      steadyStateTemp: _round(steadyState),
    );
  }

  /// Mean of the day's range, falling back to the current temperature when the
  /// high/low are missing or degenerate.
  static double _dailyMean(OutdoorConditions o) {
    if (o.highTemp <= o.lowTemp) return o.currentTemp;
    return (o.highTemp + o.lowTemp) / 2.0;
  }

  static double _round(double v) {
    // Guard against NaN/Infinity (e.g. a corrupt weather payload) so a bad
    // input degrades gracefully instead of throwing a FormatException.
    if (!v.isFinite) return v;
    return double.parse(v.toStringAsFixed(1));
  }
}

/// Maps the UI's string labels to [RoomSize]. Unknown values default to medium.
RoomSize roomSizeFromLabel(String label) => switch (label) {
  'Small' => RoomSize.small,
  'Large' => RoomSize.large,
  _ => RoomSize.medium,
};

/// Maps the UI's string labels to [SunlightExposure]. Defaults to shaded.
SunlightExposure sunlightFromLabel(String label) => switch (label) {
  'Direct Sun' => SunlightExposure.directSun,
  'Night' => SunlightExposure.night,
  _ => SunlightExposure.shaded,
};

/// Maps the UI's string labels to [ClimateSystem]. Defaults to none.
ClimateSystem climateSystemFromLabel(String label) => switch (label) {
  'Air Conditioner' => ClimateSystem.airConditioner,
  'Heater' => ClimateSystem.heater,
  _ => ClimateSystem.none,
};
