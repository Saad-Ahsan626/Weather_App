import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weather_app/core/constants/app_strings.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/data/view_model/weather_view_model.dart';
import 'package:weather_app/presentation/screens/city_search_screen.dart';

class CustomBottomNav extends ConsumerWidget {
  const CustomBottomNav({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final double height = MediaQuery.of(context).size.height;

    return Container(
      // Floor the bar height so the 56px "+" circle always fits (it overflowed
      // on very short screens where height * 0.08 fell below 56).
      height: (height * 0.08).clamp(64.0, 88.0),
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.transparent,
        border: Border(
          top: BorderSide(
            color: Colors.white.withValues(alpha: 0.15),
            width: 1,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          IconButton(
            icon: const Icon(
              CupertinoIcons.home,
              color: AppColors.textWhite,
              size: 28,
            ),
            tooltip: AppStrings.tooltipHome,
            onPressed: () async {
              final error = await ref
                  .read(weatherViewModelProvider.notifier)
                  .fetchWeatherForCurrentLocation();
              if (error != null && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(error.message),
                    backgroundColor: Colors.redAccent,
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            },
          ),
          Semantics(
            button: true,
            label: AppStrings.tooltipAddCity,
            child: GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CitySearchScreen(autofocus: true),
                ),
              ),
              child: Container(
                height: 56,
                width: 56,
                decoration: BoxDecoration(
                  color: AppColors.textWhite,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryPurple.withValues(alpha: 0.5),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: const Icon(
                  CupertinoIcons.add,
                  color: AppColors.primaryPurple,
                  size: 32,
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(
              CupertinoIcons.list_bullet,
              color: AppColors.textWhite,
              size: 28,
            ),
            tooltip: AppStrings.tooltipSavedCities,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CitySearchScreen()),
            ),
          ),
        ],
      ),
    );
  }
}
