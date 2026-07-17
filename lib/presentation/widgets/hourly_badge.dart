import 'package:flutter/material.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/presentation/widgets/scene_theme.dart';

class HourlyBadge extends StatelessWidget {
  final int hour;
  final String temperature;
  final Widget icon;
  final String amPm;
  final int chanceOfRain;
  final bool isActive;

  const HourlyBadge({
    super.key,
    required this.hour,
    required this.temperature,
    required this.icon,
    required this.amPm,
    this.chanceOfRain = 0,
    this.isActive = false,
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
        color: isActive ? accent : null,
        gradient: isActive
            ? null
            : LinearGradient(
                colors: [
                  accent.withValues(alpha: 0.6),
                  accent.withValues(alpha: 0.85),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
        border: isActive
            ? Border.all(color: Colors.white.withValues(alpha: 0.4), width: 1)
            : Border.all(color: Colors.transparent, width: 1),
        borderRadius: BorderRadius.circular(40),
        boxShadow: isActive
            ? [
                BoxShadow(
                  color: accent.withValues(alpha: 0.5),
                  blurRadius: 15,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '$hour $amPm',
            style: const TextStyle(
              color: AppColors.textWhite,
              fontSize: 14,
              fontWeight: FontWeight.w600,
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

/// Small precipitation-chance chip (e.g. "30%"). Only shown when the chance is
/// worth mentioning (> 20%); below that it renders an equally sized empty slot
/// so badges keep a consistent height.
class RainChance extends StatelessWidget {
  /// Chance of rain, shown only when it exceeds this percentage.
  static const int minShownChance = 20;

  final int chance;
  const RainChance({super.key, required this.chance});

  @override
  Widget build(BuildContext context) {
    if (chance <= minShownChance) return const SizedBox(height: 16);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.water_drop, size: 11, color: AppColors.rainBlue),
        const SizedBox(width: 2),
        Text(
          '$chance%',
          style: const TextStyle(
            color: AppColors.rainBlue,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
