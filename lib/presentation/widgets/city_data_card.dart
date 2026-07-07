import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/data/view_model/room_temp_view_model.dart';
import 'package:weather_app/presentation/screens/room_temp_screen.dart';

class CityDataCard extends ConsumerWidget {
  final String cityName;
  final String temperature;
  final String weatherCondition;
  final String highTemp;
  final String lowTemp;

  const CityDataCard({
    super.key,
    required this.cityName,
    required this.temperature,
    required this.weatherCondition,
    required this.highTemp,
    required this.lowTemp,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final indoorTemp = ref.watch(roomTempViewModelProvider);
    
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          cityName,
          style: const TextStyle(
            color: AppColors.textWhite,
            fontSize: 34,
            fontWeight: FontWeight.w400,
            letterSpacing: 0.5,
          ),
        ),

        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 48.0), // Balance the icon offset
              child: Text(
                '$temperature°',
                style: const TextStyle(
                  color: AppColors.textWhite,
                  fontSize: 96,
                  fontWeight: FontWeight.w200,
                  height: 1.1,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 20.0),
              child: IconButton(
                icon: const Icon(Icons.home_filled, color: Colors.white, size: 32),
                tooltip: 'Calculate Indoor Temperature',
                onPressed: () {
                  Navigator.push(
                    context, 
                    MaterialPageRoute(
                      builder: (_) => RoomTempScreen(outdoorTemp: double.tryParse(temperature) ?? 24.0)
                    )
                  );
                },
              ),
            ),
          ],
        ),

        if (indoorTemp != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.thermostat, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Indoor: $indoorTemp°',
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],

        Text(
          weatherCondition,
          style: TextStyle(
            color: AppColors.textWhite.withValues(alpha: 0.6),
            fontSize: 20,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),

        Text(
          'H:$highTemp°   L:$lowTemp°',
          style: const TextStyle(
            color: AppColors.textWhite,
            fontSize: 20,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
