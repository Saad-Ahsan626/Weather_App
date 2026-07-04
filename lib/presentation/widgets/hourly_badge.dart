import 'package:flutter/material.dart';
import 'package:weather_app/core/theme/app_colors.dart';

class HourlyBadge extends StatelessWidget {
  final int hour;
  final String temperature;
  final Widget icon;
  final String amPm;

  const HourlyBadge({
    super.key,
    required this.hour,
    required this.temperature,
    required this.icon,
    required this.amPm,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;

    final responsiveWidth = (screenWidth * 0.20).clamp(65.0, 90.0);

    final responsiveHeight = responsiveWidth * 1.875;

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
            AppColors.accentPurple.withValues(alpha: 0.6),
            AppColors.accentPurple.withValues(alpha: 0.8),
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
