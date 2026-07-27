import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weather_app/core/constants/app_strings.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/core/theme/app_dimens.dart';
import 'package:weather_app/core/utils/temperature.dart';
import 'package:weather_app/data/view_model/room_temp_view_model.dart';
import 'package:weather_app/data/view_model/temp_unit_view_model.dart';

class CityDataCard extends ConsumerWidget {
  final String cityName;

  /// Temperatures are passed in Celsius and formatted here in the user's chosen
  /// unit, so all readings on the card stay consistent.
  final double temperatureC;
  final String weatherCondition;
  final double highTempC;
  final double lowTempC;

  /// Primary/secondary ink colors, chosen by the parent to stay legible on the
  /// current weather background (dark ink on bright skies, white on dark ones).
  final Color foreground;
  final Color foregroundMuted;

  const CityDataCard({
    super.key,
    required this.cityName,
    required this.temperatureC,
    required this.weatherCondition,
    required this.highTempC,
    required this.lowTempC,
    this.foreground = AppColors.textWhite,
    this.foregroundMuted = Colors.white70,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final indoorTemp = ref.watch(roomTempViewModelProvider)?.indoorTemp;
    // Show the indoor split only on the exact city the estimate was calculated
    // for — which follows a recalculation from the settings drawer, so it can
    // be a saved city and not only home.
    final estimateCity = ref
        .read(roomTempViewModelProvider.notifier)
        .estimateCity;
    final bool showIndoor =
        indoorTemp != null &&
        estimateCity != null &&
        estimateCity == cityName;
    final unit = ref.watch(tempUnitProvider);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxxl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // scaleDown keeps a long city name on one line and within the card
          // (a long single-token name would otherwise overflow), matching the
          // temperature/condition fields below.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              cityName,
              textAlign: TextAlign.center,
              maxLines: 1,
              style: TextStyle(
                color: foreground,
                fontSize: 34,
                fontWeight: FontWeight.w400,
                letterSpacing: 0.5,
              ),
            ),
          ),

          FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: showIndoor
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Column(
                          children: [
                            Text(
                              AppStrings.outdoorLabel,
                              style: TextStyle(
                                color: foregroundMuted,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.2,
                              ),
                            ),
                            Text(
                              formatTemp(temperatureC, unit),
                              style: TextStyle(
                                color: foreground,
                                fontSize: 40,
                                fontWeight: FontWeight.w200,
                                height: 1.1,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 20),
                        Container(
                          height: 40,
                          width: 1,
                          color: foreground.withValues(alpha: 0.3),
                        ),
                        const SizedBox(width: 20),
                        Column(
                          children: [
                            Text(
                              AppStrings.indoorLabel,
                              style: TextStyle(
                                color: foregroundMuted,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.2,
                              ),
                            ),
                            Text(
                              formatTemp(indoorTemp, unit),
                              style: TextStyle(
                                color: foreground,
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
                      formatTemp(temperatureC, unit),
                      style: TextStyle(
                        color: foreground,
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
                color: foregroundMuted,
                fontSize: 20,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(height: 4),

          Text(
            'H:${formatTemp(highTempC, unit)}   L:${formatTemp(lowTempC, unit)}',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: foreground,
              fontSize: 20,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
