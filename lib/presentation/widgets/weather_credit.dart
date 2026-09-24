import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:weather_app/core/constants/app_strings.dart';

/// "Weather data by WeatherAPI.com", linking to the source.
///
/// WeatherAPI's free plan requires the data to be credited by name or logo
/// wherever it is used, so this appears under the forecast details and in
/// Settings. Keep it visible.
class WeatherCredit extends StatelessWidget {
  /// Ink colour; defaults to a muted white for the dark surfaces it sits on.
  final Color? color;

  const WeatherCredit({super.key, this.color});

  @override
  Widget build(BuildContext context) {
    final Color ink = color ?? Colors.white.withValues(alpha: 0.55);
    return Semantics(
      link: true,
      child: InkWell(
        onTap: () => launchUrl(
          Uri.parse(AppStrings.weatherCreditUrl),
          mode: LaunchMode.externalApplication,
        ),
        child: Padding(
          // Keeps the required credit on a comfortable tap target.
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          child: Text(
            AppStrings.weatherCredit,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: ink,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
