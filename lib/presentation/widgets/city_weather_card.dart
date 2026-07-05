import 'dart:ui';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

class CityWeatherCard extends StatelessWidget {
  final String temperature;
  final String highTemp;
  final String lowTemp;
  final String location;
  final String condition;
  final String iconPath;

  const CityWeatherCard({
    super.key,
    required this.temperature,
    required this.highTemp,
    required this.lowTemp,
    required this.location,
    required this.condition,
    required this.iconPath,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 22, top: 10),
      height: 180,
      width: double.infinity,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(32),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.secondaryPurple.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(32),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.15),
                      width: 1,
                    ),
                  ),
                ),
              ),
            ),
          ),

          Positioned(
            left: 24,
            top: 24,
            bottom: 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  temperature,
                  style: const TextStyle(
                    fontSize: 64,
                    fontWeight: FontWeight.w400,
                    color: AppColors.textWhite,
                    height: 1.1,
                  ),
                ),
                const Spacer(),
                Text(
                  'H:$highTemp°  L:$lowTemp°',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: AppColors.textWhite.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  location,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textWhite,
                  ),
                ),
              ],
            ),
          ),

          Positioned(
            right: 8,
            top: -30,
            width: 160,
            height: 160,
            child: Image.asset(iconPath, fit: BoxFit.contain),
          ),

          Positioned(
            right: 24,
            bottom: 24,
            child: Text(
              condition,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textWhite,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
