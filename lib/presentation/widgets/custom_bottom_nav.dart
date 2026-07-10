import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weather_app/core/constants/app_strings.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/core/theme/app_dimens.dart';
import 'package:weather_app/data/view_model/weather_view_model.dart';
import 'package:weather_app/data/view_model/saved_cities_view_model.dart';
import 'package:weather_app/presentation/screens/city_list_screen.dart';

class CustomBottomNav extends ConsumerWidget {
  const CustomBottomNav({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final responsivescreen = MediaQuery.of(context).size;
    final double height = responsivescreen.height;

    return Container(
      height: height * 0.08,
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
          GestureDetector(
            onTap: () => _showAddCityBottomSheet(context),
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
          IconButton(
            icon: const Icon(
              CupertinoIcons.list_bullet,
              color: AppColors.textWhite,
              size: 28,
            ),
            tooltip: AppStrings.tooltipSavedCities,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CityListScreen()),
              );
            },
          ),
        ],
      ),
    );
  }

  void _showAddCityBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => const _AddCitySheet(),
    );
  }
}

/// Bottom sheet for searching and saving a city. Extracted into its own
/// stateful widget so the [TextEditingController] is disposed properly (it used
/// to leak on every open) and so loading/validation state is self-contained.
class _AddCitySheet extends ConsumerStatefulWidget {
  const _AddCitySheet();

  @override
  ConsumerState<_AddCitySheet> createState() => _AddCitySheetState();
}

class _AddCitySheetState extends ConsumerState<_AddCitySheet> {
  final TextEditingController _cityController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _cityController.dispose();
    super.dispose();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.redAccent,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _submitCity(String value) async {
    // Validate the input before hitting the API rather than only guarding
    // against a completely empty string.
    final city = value.trim();
    if (city.isEmpty) {
      _showError(AppStrings.emptyCityError);
      return;
    }
    // A city name should be letters/spaces plus a few punctuation marks (e.g.
    // "St. John's", "Winston-Salem"). Reject digits and other symbols.
    final validCity = RegExp(r"^[\p{L} .'\-]+$", unicode: true);
    if (!validCity.hasMatch(city)) {
      _showError(AppStrings.invalidCityError);
      return;
    }

    setState(() => _isLoading = true);

    final error = await ref
        .read(weatherViewModelProvider.notifier)
        .fetchWeatherForCity(city);

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (error == null) {
      ref.read(savedCitiesProvider.notifier).addCity(city);
      Navigator.pop(context);
    } else {
      // Show the specific reason (no network / not found / server) rather than
      // a one-size-fits-all message.
      _showError(error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadii.sheet),
        ),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: AppBlur.medium, sigmaY: AppBlur.medium),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            decoration: BoxDecoration(
              color: AppColors.secondaryPurple.withValues(alpha: 0.8),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppRadii.sheet),
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: AppOpacities.glassBorder),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  AppStrings.addCityTitle,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                TextField(
                  controller: _cityController,
                  style: const TextStyle(color: Colors.white),
                  autofocus: true,
                  enabled: !_isLoading,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: AppStrings.cityHint,
                    hintStyle: TextStyle(
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                    filled: true,
                    fillColor: Colors.white.withValues(
                      alpha: AppOpacities.glassFill,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadii.md),
                      borderSide: BorderSide.none,
                    ),
                    prefixIcon: const Icon(
                      CupertinoIcons.search,
                      color: Colors.white,
                    ),
                  ),
                  onSubmitted: _submitCity,
                ),
                const SizedBox(height: AppSpacing.xl),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accentPurple,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadii.md),
                      ),
                    ),
                    onPressed: _isLoading
                        ? null
                        : () => _submitCity(_cityController.text),
                    child: _isLoading
                        ? const SizedBox(
                            height: 24,
                            width: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text(
                            AppStrings.searchAndSave,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
