import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weather_app/core/utils/room_thermal_model.dart';

/// Holds the most recent room temperature estimate (or `null` before the user
/// has run a calculation). The physics lives in [RoomThermalModel]; this
/// notifier is just the Riverpod adapter around it.
/// The room settings behind the current estimate, kept so it can be worked out
/// again against fresher outdoor conditions.
class RoomTempInputs {
  final String roomSize;
  final String sunlight;
  final String climateSystem;
  final double targetTemp;
  final double runtimeMinutes;

  const RoomTempInputs({
    required this.roomSize,
    required this.sunlight,
    required this.climateSystem,
    required this.targetTemp,
    required this.runtimeMinutes,
  });
}

class RoomTempViewModel extends Notifier<RoomTempEstimate?> {
  /// The city the current estimate was calculated for (its display name). Lets
  /// the home screen show the indoor reading on exactly that city's card —
  /// which may be a saved city, not just home — after a recalculation. Set in
  /// lockstep with [state], so any widget that watches the estimate also sees
  /// the matching city on the same rebuild.
  String? estimateCity;

  RoomTempInputs? _inputs;

  @override
  RoomTempEstimate? build() => null;

  /// Works the estimate out again from fresh conditions for the same city, so
  /// the indoor number never sits next to an outdoor number it wasn't derived
  /// from. Does nothing for a different city or before any calculation.
  void refreshFor({required String city, required OutdoorConditions outdoor}) {
    final inputs = _inputs;
    if (inputs == null || estimateCity == null || estimateCity != city) return;
    state = RoomThermalModel.estimate(
      outdoor: outdoor,
      roomSize: roomSizeFromLabel(inputs.roomSize),
      sunlight: sunlightFromLabel(inputs.sunlight),
      system: climateSystemFromLabel(inputs.climateSystem),
      targetTemp: inputs.targetTemp,
      runtimeMinutes: inputs.runtimeMinutes,
    );
  }

  void calculateRoomTemp({
    required OutdoorConditions outdoor,
    required String forCity,
    required String roomSize,
    required String sunlight,
    required String climateSystem,
    double targetTemp = 24.0,
    double runtimeMinutes = 60.0,
  }) {
    estimateCity = forCity;
    _inputs = RoomTempInputs(
      roomSize: roomSize,
      sunlight: sunlight,
      climateSystem: climateSystem,
      targetTemp: targetTemp,
      runtimeMinutes: runtimeMinutes,
    );
    state = RoomThermalModel.estimate(
      outdoor: outdoor,
      roomSize: roomSizeFromLabel(roomSize),
      sunlight: sunlightFromLabel(sunlight),
      system: climateSystemFromLabel(climateSystem),
      targetTemp: targetTemp,
      runtimeMinutes: runtimeMinutes,
    );
  }
}

final roomTempViewModelProvider =
    NotifierProvider<RoomTempViewModel, RoomTempEstimate?>(() {
      return RoomTempViewModel();
    });
