import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weather_app/core/constants/app_strings.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/core/theme/app_dimens.dart';
import 'package:weather_app/core/utils/home_scene.dart';
import 'package:weather_app/core/utils/temperature.dart';
import 'package:weather_app/data/view_model/room_temp_view_model.dart';
import 'package:weather_app/presentation/widgets/city_data_card.dart';
import 'package:weather_app/presentation/widgets/error_state_view.dart';
import 'package:weather_app/presentation/widgets/forecast_section.dart';
import 'package:weather_app/presentation/widgets/scene_theme.dart';
import 'package:weather_app/presentation/widgets/custom_bottom_nav.dart';
import 'package:weather_app/presentation/widgets/unit_toggle.dart';
import 'package:weather_app/presentation/widgets/weather_details.dart';
import 'package:weather_app/presentation/widgets/weather_skeleton.dart';
import 'package:weather_app/data/view_model/temp_unit_view_model.dart';
import 'package:weather_app/data/view_model/weather_view_model.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Full-scene background chosen from the current weather — of the home
          // city or whichever saved city is being viewed. Cross-fades on change,
          // so switching to a rainy saved city slides into the rainy scene.
          Positioned.fill(
            child: Consumer(
              builder: (context, ref, child) {
                final data = ref.watch(weatherViewModelProvider).asData?.value;
                final scene = data != null
                    ? homeSceneFor(data.weatherCondition, data.isDay)
                    : fallbackHomeScene();
                return AnimatedSwitcher(
                  duration: AppDurations.medium,
                  // Default AnimatedSwitcher uses a *loose* Stack, which lets the
                  // image size to its own aspect (letterboxed). Expand so
                  // BoxFit.cover fills the whole screen.
                  layoutBuilder: (currentChild, previousChildren) => Stack(
                    fit: StackFit.expand,
                    children: [...previousChildren, ?currentChild],
                  ),
                  child: Image.asset(
                    scene.background,
                    key: ValueKey(scene.background),
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const ColoredBox(color: AppColors.backgroundDark),
                  ),
                );
              },
            ),
          ),

          Positioned(
            top: MediaQuery.sizeOf(context).height * 0.06,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Consumer(
                builder: (context, ref, child) {
                  final weatherState = ref.watch(weatherViewModelProvider);

                  return weatherState.when(
                    loading: () => const SizedBox(
                      height: 200,
                      child: Center(child: HeaderSkeleton()),
                    ),
                    // The full error explanation lives in the sheet below. If
                    // the user has already computed an indoor estimate, surface
                    // it here so the number they calculated isn't lost when the
                    // weather fetch failed; otherwise keep the area empty.
                    error: (err, stack) {
                      final estimate = ref.watch(roomTempViewModelProvider);
                      if (estimate == null) {
                        return const SizedBox(height: 200);
                      }
                      final scene = fallbackHomeScene();
                      return _IndoorEstimateHeader(
                        indoorC: estimate.indoorTemp,
                        unit: ref.watch(tempUnitProvider),
                        foreground: scene.foreground,
                        foregroundMuted: scene.foregroundMuted,
                      );
                    },
                    data: (weather) {
                      final scene = homeSceneFor(
                        weather.weatherCondition,
                        weather.isDay,
                      );
                      final homeCity = ref
                          .read(weatherViewModelProvider.notifier)
                          .homeCity;
                      return CityDataCard(
                        cityName: weather.cityName,
                        temperatureC: weather.temperature,
                        weatherCondition: weather.weatherCondition,
                        highTempC: weather.highTemp,
                        lowTempC: weather.lowTemp,
                        isHomeCity:
                            homeCity != null && homeCity == weather.cityName,
                        foreground: scene.foreground,
                        foregroundMuted: scene.foregroundMuted,
                      );
                    },
                  );
                },
              ),
            ),
          ),

          // °C / °F unit switch, pinned top-right.
          const Positioned(
            top: 0,
            right: AppSpacing.lg,
            child: SafeArea(bottom: false, child: UnitToggle()),
          ),

          DraggableScrollableSheet(
            initialChildSize: 0.42,
            minChildSize: 0.42,
            maxChildSize: 0.75,
            builder: (context, scrollController) {
              return Consumer(
                builder: (context, ref, _) {
                  final data = ref
                      .watch(weatherViewModelProvider)
                      .asData
                      ?.value;
                  final scene = data != null
                      ? homeSceneFor(data.weatherCondition, data.isDay)
                      : fallbackHomeScene();
                  return ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(40),
                    ),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                      child: Container(
                        decoration: BoxDecoration(
                          // Glass fill tinted to the current weather.
                          color: scene.sheetColor,
                          border: Border(
                            top: BorderSide(
                              color: Colors.white.withValues(alpha: 0.2),
                              width: 1,
                            ),
                          ),
                        ),
                        // Pushes the accent down to the forecast + detail cards.
                        child: SceneTheme(
                          accent: scene.cardColor,
                          child: Column(
                            children: [
                              Expanded(
                                child: Consumer(
                                  builder: (context, ref, child) {
                                    final weatherState = ref.watch(
                                      weatherViewModelProvider,
                                    );
                                    final unit = ref.watch(tempUnitProvider);

                                    return weatherState.when(
                                      loading: () =>
                                          const SingleChildScrollView(
                                            physics:
                                                NeverScrollableScrollPhysics(),
                                            child: SheetSkeleton(),
                                          ),
                                      error: (err, stack) => ErrorStateView(
                                        error: err,
                                        onRetry: () => ref
                                            .read(
                                              weatherViewModelProvider.notifier,
                                            )
                                            .fetchWeatherForCurrentLocation(),
                                      ),
                                      data: (weather) => RefreshIndicator(
                                        color: Colors.white,
                                        backgroundColor:
                                            AppColors.primaryPurple,
                                        onRefresh: () async {
                                          // Reload whatever city is currently shown.
                                          // For the home city this refreshes via the
                                          // stable anchored coordinate so its name
                                          // can't drift to a neighbour.
                                          final error = await ref
                                              .read(
                                                weatherViewModelProvider
                                                    .notifier,
                                              )
                                              .refreshCurrent();
                                          if (error != null &&
                                              context.mounted) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Text(error.message),
                                                backgroundColor:
                                                    Colors.redAccent,
                                                duration: const Duration(
                                                  seconds: 2,
                                                ),
                                              ),
                                            );
                                          }
                                        },
                                        child: SingleChildScrollView(
                                          controller: scrollController,
                                          physics:
                                              const AlwaysScrollableScrollPhysics(),
                                          child: Column(
                                            children: [
                                              const SizedBox(height: 12),
                                              Container(
                                                height: 5,
                                                width: 50,
                                                decoration: BoxDecoration(
                                                  color: Colors.black
                                                      .withValues(alpha: 0.3),
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                              ),
                                              const SizedBox(height: 20),
                                              ForecastSection(
                                                weather: weather,
                                                unit: unit,
                                              ),

                                              const SizedBox(height: 20),

                                              WeatherDetails(
                                                airQuality: weather.airQuality,
                                                uvIndex: weather.uvIndex
                                                    .round()
                                                    .toString(),
                                                sunrise: weather.sunrise,
                                                sunset: weather.sunset,
                                                windSpeed:
                                                    '${weather.windSpeed} km/h',
                                                windDegree: weather.windDegree,
                                                rainFall:
                                                    '${weather.rainFall} mm',
                                                feelsLike: formatTemp(
                                                  weather.feelsLike,
                                                  unit,
                                                  degreeSymbol: false,
                                                ),
                                                humidity: '${weather.humidity}',
                                                visibility:
                                                    '${weather.visibility} km',
                                                pressureHpa: weather.pressure,
                                              ),
                                              const SizedBox(height: 20),
                                            ],
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              const SafeArea(
                                top: false,
                                child: CustomBottomNav(),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Header shown when the weather fetch failed but the user has already computed
/// an indoor estimate — so their calculated number is still visible.
class _IndoorEstimateHeader extends StatelessWidget {
  final double indoorC;
  final TempUnit unit;
  final Color foreground;
  final Color foregroundMuted;

  const _IndoorEstimateHeader({
    required this.indoorC,
    required this.unit,
    required this.foreground,
    required this.foregroundMuted,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 200,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            AppStrings.indoorEstimateLabel,
            style: TextStyle(
              color: foregroundMuted,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            formatTemp(indoorC, unit),
            style: TextStyle(
              color: foreground,
              fontSize: 64,
              fontWeight: FontWeight.w300,
            ),
          ),
        ],
      ),
    );
  }
}
