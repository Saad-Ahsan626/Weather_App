import 'package:flutter/material.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/presentation/widgets/detail_graphics.dart';
import 'package:weather_app/presentation/widgets/weather_card.dart';

class WeatherDetails extends StatelessWidget {
  final String airQuality;
  final String uvIndex;
  final String sunrise;
  final String sunset;
  final String windSpeed;
  final int windDegree;
  final String rainFall;
  final String feelsLike;
  final String humidity;
  final String visibility;
  final int pressureHpa;

  /// Optional key on the Air Quality reading, so a parent can find where it
  /// sits (the home sheet rests where it begins).
  final Key? airQualityValueKey;

  const WeatherDetails({
    super.key,
    this.airQualityValueKey,
    required this.airQuality,
    required this.uvIndex,
    required this.sunrise,
    required this.sunset,
    required this.windSpeed,
    required this.windDegree,
    required this.rainFall,
    required this.feelsLike,
    required this.humidity,
    required this.visibility,
    required this.pressureHpa,
  });

  /// The reading, or a dash when the service didn't report one.
  String get airQualityLabel => airQuality.isEmpty ? '—' : airQuality;

  double get airQualityProgress {
    try {
      final value = int.parse(airQuality.split('-').first);
      return (value / 10).clamp(0.0, 1.0);
    } catch (e) {
      // Unknown or unparseable — show an empty bar rather than a made-up level.
      return 0.0;
    }
  }

  double get uvProgress {
    try {
      final value = double.parse(uvIndex);
      return (value / 11).clamp(0.0, 1.0);
    } catch (e) {
      return 0.1;
    }
  }

  /// WHO UV-exposure bucket derived from the actual index.
  String get uvLabel {
    final v = double.tryParse(uvIndex) ?? 0;
    if (v < 3) return 'Low';
    if (v < 6) return 'Moderate';
    if (v < 8) return 'High';
    if (v < 11) return 'Very High';
    return 'Extreme';
  }

  /// Caption derived from the humidity percentage.
  String get humidityLabel {
    final v = int.tryParse(humidity) ?? 0;
    if (v < 30) return 'The air is dry.';
    if (v < 60) return 'Comfortable humidity.';
    return 'The air feels humid.';
  }

  /// Caption derived from the visibility distance (e.g. "10 km").
  String get visibilityLabel {
    final v = double.tryParse(visibility.split(' ').first) ?? 0;
    if (v >= 10) return 'Clear, open view.';
    if (v >= 4) return 'Moderately clear.';
    return 'Reduced visibility.';
  }

  @override
  Widget build(BuildContext context) {
    // Use absolute cell heights (mainAxisExtent) that grow with the user's text
    // scale, so the fixed-size titles/values/graphics always fit regardless of
    // screen width — the grid can't scroll, so a too-short cell would overflow.
    final double textScale = MediaQuery.textScalerOf(
      context,
    ).scale(1.0).clamp(1.0, 1.6);
    final double gridCellHeight = 200 * textScale;
    final double airQualityHeight = 184 * textScale;
    // The cell-height math above caps at 1.6x; clamp the *rendered* text scale
    // to the same cap so cell contents can't outgrow the fixed-height cells at
    // very large accessibility font sizes (the grid can't scroll).
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.6,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: airQualityHeight,
              width: double.infinity,
              child: WeatherCard(
                title: 'Air Quality',
                icon: const Icon(Icons.blur_on, color: Colors.white, size: 16),
                info: 'Based on the GB-DEFRA index.',
                customChild: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      airQualityLabel,
                      key: airQualityValueKey,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    _ProgressBar(
                      progress: airQualityProgress,
                      semanticLabel: 'Air quality level',
                    ),
                    const Spacer(),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            GridView(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                mainAxisExtent: gridCellHeight,
              ),
              children: [
                WeatherCard(
                  title: 'UV Index',
                  icon: const Icon(
                    Icons.wb_sunny_outlined,
                    color: Colors.white,
                    size: 16,
                  ),
                  info: uvLabel,
                  customChild: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        uvIndex,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const Spacer(),
                      _ProgressBar(
                        progress: uvProgress,
                        semanticLabel: 'UV level',
                      ),
                      const Spacer(),
                    ],
                  ),
                ),
                WeatherCard(
                  title: 'Sunrise',
                  icon: const Icon(
                    Icons.wb_twilight,
                    color: Colors.white,
                    size: 16,
                  ),
                  customChild: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // scaleDown keeps the time on one line on very narrow cells
                      // (wrapping would blow up the cell height and overflow).
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          sunrise,
                          maxLines: 1,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Spacer(),
                      SunriseArc(progress: sunProgress(sunrise, sunset)),
                      const SizedBox(height: 6),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          sunset.isEmpty ? 'Sunset: --' : 'Sunset: $sunset',
                          maxLines: 1,
                          style: TextStyle(
                            color: AppColors.textWhite.withValues(alpha: 0.8),
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                WeatherCard(
                  title: 'Wind',
                  icon: const Icon(Icons.air, color: Colors.white, size: 16),
                  customChild: WindCompass(
                    speedLabel: windSpeed.replaceFirst(' ', '\n'),
                    degree: windDegree,
                  ),
                ),
                WeatherCard(
                  title: 'Rainfall',
                  icon: const Icon(
                    Icons.water_drop_outlined,
                    color: Colors.white,
                    size: 16,
                  ),
                  value: rainFall,
                  info: 'Recent precipitation total.',
                ),
                WeatherCard(
                  title: 'Feels Like',
                  icon: const Icon(
                    Icons.thermostat_outlined,
                    color: Colors.white,
                    size: 16,
                  ),
                  value: '$feelsLike°',
                  info: 'How warm it actually feels.',
                ),
                WeatherCard(
                  title: 'Humidity',
                  icon: const Icon(Icons.water, color: Colors.white, size: 16),
                  value: '$humidity%',
                  info: humidityLabel,
                ),
                WeatherCard(
                  title: 'Visibility',
                  icon: const Icon(
                    Icons.visibility_outlined,
                    color: Colors.white,
                    size: 16,
                  ),
                  value: visibility,
                  info: visibilityLabel,
                ),
                WeatherCard(
                  title: 'Pressure',
                  icon: const Icon(Icons.speed, color: Colors.white, size: 16),
                  customChild: PressureGauge(pressure: pressureHpa),
                ),
              ],
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final double progress;

  /// Spoken description for screen readers — the bar is a purely visual meter,
  /// so it exposes the level as a percentage (the raw value is shown as text
  /// above it).
  final String? semanticLabel;

  const _ProgressBar({required this.progress, this.semanticLabel});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      value: '${(progress.clamp(0.0, 1.0) * 100).round()} percent',
      child: SizedBox(
        height: 10,
        width: double.infinity,
        child: LayoutBuilder(
        builder: (context, constraints) {
          const dotSize = 8.0;
          final maxLeft = constraints.maxWidth - dotSize;
          final leftPosition = maxLeft * progress.clamp(0.0, 1.0);

          return Stack(
            alignment: Alignment.centerLeft,
            children: [
              Container(
                height: 4,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF38618a),
                      Color(0xFF8841a1),
                      Color(0xFFd1498c),
                      Color(0xFFe96d71),
                    ],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                ),
              ),
              Positioned(
                left: leftPosition,
                child: Container(
                  height: dotSize,
                  width: dotSize,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.white.withValues(alpha: 0.8),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
        ),
      ),
    );
  }
}
