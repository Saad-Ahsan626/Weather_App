import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/presentation/widgets/city_data_card.dart';
import 'package:weather_app/presentation/widgets/hourly_badge.dart';
import 'package:weather_app/presentation/widgets/weekly_badge.dart';
import 'package:weather_app/presentation/widgets/custom_bottom_nav.dart';
import 'package:weather_app/presentation/widgets/weather_details.dart';
import 'package:weather_app/data/view_model/weather_view_model.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isHourlySelected = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/background.png',
              fit: BoxFit.cover,
            ),
          ),
          Positioned(
            top: MediaQuery.sizeOf(context).height * 0.32,
            left: 0,
            right: 0,
            child: Image.asset('assets/images/house.png', fit: BoxFit.cover),
          ),

          Positioned(
            top: 0,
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
                    child: Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  ),
                  error: (err, stack) => const SizedBox(
                    height: 200,
                    child: Center(
                      child: Text(
                        'Error',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                  data: (weather) => CityDataCard(
                    cityName: weather.cityName,
                    temperature: weather.temperature.round().toString(),
                    weatherCondition: weather.weatherCondition,
                    highTemp: weather.highTemp.round().toString(),
                    lowTemp: weather.lowTemp.round().toString(),
                  ),
                );
              },
            ),
            ),
          ),

          DraggableScrollableSheet(
            initialChildSize: 0.32,
            minChildSize: 0.32,
            maxChildSize: 0.75,
            builder: (context, scrollController) {
              return ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(40),
                ),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.primaryPurple.withValues(alpha: 0.3),
                      border: Border(
                        top: BorderSide(
                          color: Colors.white.withValues(alpha: 0.2),
                          width: 1,
                        ),
                      ),
                    ),
                    child: Column(
                      children: [
                        Expanded(
                          child: Consumer(
                            builder: (context, ref, child) {
                              final weatherState = ref.watch(
                                weatherViewModelProvider,
                              );

                              return weatherState.when(
                                loading: () => const Center(
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                  ),
                                ),
                                error: (err, stack) {
                                  return Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          "Oops! Something went wrong.",
                                          style: const TextStyle(
                                            color: Colors.white,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                        TextButton(
                                          onPressed: () {
                                            ref.invalidate(
                                              weatherViewModelProvider,
                                            );
                                          },
                                          child: const Text(
                                            'Retry',
                                            style: TextStyle(
                                              color: Colors.blueAccent,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                                data: (weather) => RefreshIndicator(
                                  onRefresh: () async {
                                    final currentWeather = ref.read(weatherViewModelProvider).value;
                                    if (currentWeather != null) {
                                      await ref.read(weatherViewModelProvider.notifier).fetchWeatherForCity(currentWeather.cityName);
                                    }
                                  },
                                  child: SingleChildScrollView(
                                    controller: scrollController,
                                    physics: const AlwaysScrollableScrollPhysics(),
                                    child: Column(
                                      children: [
                                        const SizedBox(height: 12),
                                      Container(
                                        height: 5,
                                        width: 50,
                                        decoration: BoxDecoration(
                                          color: Colors.black.withValues(
                                            alpha: 0.3,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 20),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 24.0,
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            GestureDetector(
                                              onTap: () {
                                                setState(() {
                                                  _isHourlySelected = true;
                                                });
                                              },
                                              child: Text(
                                                'Hourly Forecast',
                                                style: TextStyle(
                                                  color: _isHourlySelected
                                                      ? AppColors.textWhite
                                                      : AppColors.textWhite
                                                            .withValues(
                                                              alpha: 0.6,
                                                            ),
                                                  fontSize: 16,
                                                  fontWeight: _isHourlySelected
                                                      ? FontWeight.bold
                                                      : FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                            GestureDetector(
                                              onTap: () {
                                                setState(() {
                                                  _isHourlySelected = false;
                                                });
                                              },
                                              child: Text(
                                                'Weekly Forecast',
                                                style: TextStyle(
                                                  color: !_isHourlySelected
                                                      ? AppColors.textWhite
                                                      : AppColors.textWhite
                                                            .withValues(
                                                              alpha: 0.6,
                                                            ),
                                                  fontSize: 16,
                                                  fontWeight: !_isHourlySelected
                                                      ? FontWeight.bold
                                                      : FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Divider(
                                        color: Colors.white.withValues(
                                          alpha: 0.2,
                                        ),
                                        thickness: 1,
                                      ),
                                      const SizedBox(height: 20),

                                      SizedBox(
                                        height: 160,
                                        child: _isHourlySelected
                                            ? ListView.builder(
                                                scrollDirection:
                                                    Axis.horizontal,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 20,
                                                    ),
                                                itemCount: weather
                                                    .hourlyForecast
                                                    .length,
                                                itemBuilder: (context, index) {
                                                  final hourData = weather
                                                      .hourlyForecast[index];
                                                  return Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                          right: 12.0,
                                                        ),
                                                    child: HourlyBadge(
                                                      hour: hourData.hour,
                                                      amPm: hourData.amPm,
                                                      temperature:
                                                          '${hourData.temperature.round()}°',
                                                      icon: Image.asset(
                                                        hourData.iconPath,
                                                      ),
                                                      isActive:
                                                          hourData.isActive,
                                                    ),
                                                  );
                                                },
                                              )
                                            : ListView.builder(
                                                scrollDirection:
                                                    Axis.horizontal,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 20,
                                                    ),
                                                itemCount: weather
                                                    .weeklyForecast
                                                    .length,
                                                itemBuilder: (context, index) {
                                                  final dayData = weather
                                                      .weeklyForecast[index];
                                                  return Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                          right: 12.0,
                                                        ),
                                                    child: WeeklyBadge(
                                                      day: dayData.day,
                                                      temperature:
                                                          '${dayData.temperature.round()}°',
                                                      icon: Image.asset(
                                                        dayData.iconPath,
                                                      ),
                                                    ),
                                                  );
                                                },
                                              ),
                                      ),

                                      const SizedBox(height: 20),

                                      WeatherDetails(
                                        airQuality: weather.airQuality,
                                        uvIndex: weather.uvIndex
                                            .round()
                                            .toString(),
                                        sunrise: weather.sunrise,
                                        windSpeed: '${weather.windSpeed} km/h',
                                        rainFall: '${weather.rainFall} mm',
                                        feelsLike:
                                            '${weather.feelsLike.round()}',
                                        humidity: '${weather.humidity}',
                                        visibility: '${weather.visibility} km',
                                        pressure: '${weather.pressure} hPa',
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
              );
            },
          ),
        ],
      ),
    );
  }
}
