import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/data/view_model/room_temp_view_model.dart';
import 'package:weather_app/data/view_model/weather_view_model.dart';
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
    final homeCity = ref.read(weatherViewModelProvider.notifier).homeCity;
    final isHomeCity = homeCity != null && homeCity == cityName;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            cityName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textWhite,
              fontSize: 34,
              fontWeight: FontWeight.w400,
              letterSpacing: 0.5,
            ),
          ),

          FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: (indoorTemp != null && isHomeCity)
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Column(
                          children: [
                            const Text(
                              'OUTDOOR',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.2,
                              ),
                            ),
                            Text(
                              '$temperature°',
                              style: const TextStyle(
                                color: AppColors.textWhite,
                                fontSize: 40,
                                fontWeight: FontWeight.w200,
                                height: 1.1,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 20),
                        Container(height: 40, width: 1, color: Colors.white30),
                        const SizedBox(width: 20),
                        Column(
                          children: [
                            const Text(
                              'INDOOR',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.2,
                              ),
                            ),
                            Text(
                              '$indoorTemp°',
                              style: const TextStyle(
                                color: AppColors.textWhite,
                                fontSize: 40,
                                fontWeight: FontWeight.w300,
                                height: 1.1,
                              ),
                            ),
                          ],
                        ),
                      ],
                    )
                  : Text(
                      '$temperature°',
                      style: const TextStyle(
                        color: AppColors.textWhite,
                        fontSize: 40,
                        fontWeight: FontWeight.w200,
                        height: 1.1,
                      ),
                    ),
            ),
          ),

          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              weatherCondition
                  .split(' ')
                  .map(
                    (word) => word.isEmpty
                        ? ''
                        : '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}',
                  )
                  .join(' '),
              textAlign: TextAlign.center,
              maxLines: 1,
              style: TextStyle(
                color: AppColors.textWhite.withValues(alpha: 0.6),
                fontSize: 20,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(height: 4),

          Text(
            'H:$highTemp°   L:$lowTemp°',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textWhite,
              fontSize: 20,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
