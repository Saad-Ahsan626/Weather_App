import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';

class RoomTempViewModel extends Notifier<double?> {
  @override
  double? build() {
    return null;
  }

  void calculateRoomTemp({
    required double outdoorTemp,
    required String roomSize,
    required String sunlight,
    required String climateSystem,
    double targetTemp = 24.0,
    double runtime = 0.0,
  }) {
    double deltaLoad = 0.0;
    if (sunlight == 'Direct Sun') {
      deltaLoad = 2.0;
    } else if (sunlight == 'Shaded') {
      deltaLoad = 0.5;
    } else if (sunlight == 'Night') {
      deltaLoad = 0.0;
    }

    double naturalTemp = outdoorTemp + deltaLoad;

    if (climateSystem == 'None') {
      state = double.parse(naturalTemp.toStringAsFixed(1));
      return;
    }

    double balanceTemp = targetTemp + deltaLoad;

    double k = 0.025;
    if (roomSize == 'Small')
      k = 0.04;
    else if (roomSize == 'Medium')
      k = 0.025;
    else if (roomSize == 'Large')
      k = 0.015;

    double finalTemp =
        balanceTemp + (naturalTemp - balanceTemp) * math.exp(-k * runtime);

    state = double.parse(finalTemp.toStringAsFixed(1));
  }
}

final roomTempViewModelProvider = NotifierProvider<RoomTempViewModel, double?>(
  () {
    return RoomTempViewModel();
  },
);
