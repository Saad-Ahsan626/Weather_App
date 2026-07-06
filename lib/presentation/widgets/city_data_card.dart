import 'package:flutter/material.dart';
import 'package:weather_app/core/theme/app_colors.dart';

class CityDataCard extends StatelessWidget {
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
  Widget build(BuildContext context) {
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

        Text(
          '$temperature°',
          style: const TextStyle(
            color: AppColors.textWhite,
            fontSize: 96,
            fontWeight: FontWeight.w200,
            height: 1.1,
          ),
        ),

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
