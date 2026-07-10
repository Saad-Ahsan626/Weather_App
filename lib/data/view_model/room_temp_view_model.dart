import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weather_app/core/utils/room_thermal_model.dart';

/// Holds the most recent room temperature estimate (or `null` before the user
/// has run a calculation). The physics lives in [RoomThermalModel]; this
/// notifier is just the Riverpod adapter around it.
class RoomTempViewModel extends Notifier<RoomTempEstimate?> {
  @override
  RoomTempEstimate? build() => null;

  void calculateRoomTemp({
    required OutdoorConditions outdoor,
    required String roomSize,
    required String sunlight,
    required String climateSystem,
    double targetTemp = 24.0,
    double runtimeMinutes = 60.0,
  }) {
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
