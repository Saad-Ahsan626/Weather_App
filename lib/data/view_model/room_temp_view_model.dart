import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weather_app/core/utils/room_thermal_model.dart';

/// Holds the most recent room temperature estimate (or `null` before the user
/// has run a calculation). The physics lives in [RoomThermalModel]; this
/// notifier is just the Riverpod adapter around it.
class RoomTempViewModel extends Notifier<RoomTempEstimate?> {
  /// The city the current estimate was calculated for (its display name). Lets
  /// the home screen show the indoor reading on exactly that city's card —
  /// which may be a saved city, not just home — after a recalculation. Set in
  /// lockstep with [state], so any widget that watches the estimate also sees
  /// the matching city on the same rebuild.
  String? estimateCity;

  @override
  RoomTempEstimate? build() => null;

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
