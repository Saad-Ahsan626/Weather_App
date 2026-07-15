import 'package:flutter/material.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/presentation/widgets/hourly_badge.dart';
import 'package:weather_app/presentation/widgets/scene_theme.dart';

class WeeklyBadge extends StatelessWidget {
  final String day;
  final String temperature;
  final Widget icon;
  final int chanceOfRain;

  const WeeklyBadge({
    super.key,
    required this.day,
    required this.temperature,
    required this.icon,
    this.chanceOfRain = 0,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;

    final responsiveWidth = (screenWidth * 0.20).clamp(65.0, 90.0);

    final responsiveHeight = responsiveWidth * 1.875;
    // Tint to the current weather scene (falls back to the app accent).
    final accent = SceneTheme.accentOf(context);

    return Container(
      width: responsiveWidth,
      height: responsiveHeight,
      padding: EdgeInsets.symmetric(
        vertical: responsiveHeight * 0.1,
        horizontal: responsiveWidth * 0.05,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            accent.withValues(alpha: 0.6),
            accent.withValues(alpha: 0.85),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(40),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            day,
            style: const TextStyle(
              color: AppColors.textWhite,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),

          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 8.0,
                horizontal: 12.0,
              ),
              child: FittedBox(fit: BoxFit.contain, child: icon),
            ),
          ),

          RainChance(chance: chanceOfRain),

          Text(
            temperature,
            style: const TextStyle(
              color: AppColors.textWhite,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
