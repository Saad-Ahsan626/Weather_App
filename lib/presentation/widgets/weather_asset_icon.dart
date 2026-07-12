import 'package:flutter/material.dart';
import 'package:weather_app/core/theme/app_colors.dart';

/// Renders a weather icon from an asset path, degrading gracefully instead of
/// throwing. [Image.asset] throws on an empty or missing path — and the API can
/// legitimately omit an icon, leaving [WeatherModel.iconPath] as `''` — so both
/// the empty-path case and a load failure fall back to a neutral cloud glyph.
class WeatherAssetIcon extends StatelessWidget {
  final String path;

  const WeatherAssetIcon({super.key, required this.path});

  @override
  Widget build(BuildContext context) {
    if (path.isEmpty) return const _FallbackIcon();
    return Image.asset(
      path,
      errorBuilder: (context, error, stackTrace) => const _FallbackIcon(),
    );
  }
}

class _FallbackIcon extends StatelessWidget {
  const _FallbackIcon();

  @override
  Widget build(BuildContext context) {
    return Icon(
      Icons.cloud_outlined,
      color: AppColors.textWhite.withValues(alpha: 0.7),
    );
  }
}
