import 'package:flutter/material.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/presentation/widgets/scene_theme.dart';

class WeatherCard extends StatelessWidget {
  final String title;
  final String? value;
  final Widget icon;
  final String? info;
  final Widget? customChild;

  const WeatherCard({
    super.key,
    required this.title,
    this.value,
    required this.icon,
    this.info,
    this.customChild,
  });

  @override
  Widget build(BuildContext context) {
    // Tint the card to the current weather scene (falls back to the app accent).
    final fill = SceneTheme.accentOf(context).withValues(alpha: 0.5);
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        width: double.infinity,

        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.15),
            width: 1,
          ),
        ),
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Opacity(
                  opacity: 0.6,
                  child: SizedBox(width: 16, height: 16, child: icon),
                ),
                const SizedBox(width: 6),
                // Flexible + ellipsis so a long title ("AIR QUALITY",
                // "VISIBILITY") can't overflow the card on a narrow cell.
                Flexible(
                  child: Text(
                    title.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.textWhite.withValues(alpha: 0.6),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            if (customChild != null)
              Expanded(child: customChild!)
            else if (value != null)
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value!,
                  style: const TextStyle(
                    color: AppColors.textWhite,
                    fontSize: 34,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),

            if (customChild == null) const Spacer(),

            if (info != null)
              Text(
                info!,
                style: TextStyle(
                  color: AppColors.textWhite.withValues(alpha: 0.8),
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
      ),
    );
  }
}
