import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weather_app/core/constants/app_strings.dart';
import 'package:weather_app/core/theme/app_dimens.dart';
import 'package:weather_app/core/utils/temperature.dart';
import 'package:weather_app/data/view_model/saved_cities_view_model.dart';
import 'package:weather_app/data/view_model/temp_unit_view_model.dart';
import 'package:weather_app/data/view_model/weather_view_model.dart';

/// Add-a-city screen opened from the "+" button: a search field and a unit
/// switch in the overflow menu — nothing else. The saved-cities list lives on
/// its own screen ([SavedCitiesScreen]), reached from the bottom bar.
class CitySearchScreen extends ConsumerStatefulWidget {
  /// Whether to focus the search field immediately (true when opened via "+").
  final bool autofocus;
  const CitySearchScreen({super.key, this.autofocus = false});

  @override
  ConsumerState<CitySearchScreen> createState() => _CitySearchScreenState();
}

class _CitySearchScreenState extends ConsumerState<CitySearchScreen> {
  final TextEditingController _controller = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _controller.dispose();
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

  Future<void> _submit(String value) async {
    final city = value.trim();
    if (city.isEmpty) {
      _showError(AppStrings.emptyCityError);
      return;
    }
    // Allow letters, digits, spaces and a few punctuation marks so real names
    // like "Washington, D.C." or "1st District" aren't rejected.
    final validCity = RegExp(r"^[\p{L}\p{N} .,'\-]+$", unicode: true);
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
      Navigator.pop(context); // back to home, now showing the searched city
    } else {
      _showError(error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          AppStrings.addCityTitle,
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/background.png',
              fit: BoxFit.cover,
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                children: [
                  _searchField(),
                  const SizedBox(height: AppSpacing.lg),
                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            CupertinoIcons.search,
                            size: 42,
                            color: Colors.white.withValues(alpha: 0.25),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          const Text(
                            AppStrings.searchEmptyHint,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white54,
                              fontSize: 15,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _searchField() {
    return TextField(
      controller: _controller,
      autofocus: widget.autofocus,
      enabled: !_isLoading,
      style: const TextStyle(color: Colors.white),
      textInputAction: TextInputAction.search,
      onSubmitted: _submit,
      decoration: InputDecoration(
        hintText: AppStrings.searchHint,
        hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
        filled: true,
        fillColor: Colors.black.withValues(alpha: AppOpacities.scrim),
        prefixIcon: const Icon(CupertinoIcons.search, color: Colors.white70),
        suffixIcon: _isLoading
            ? const Padding(
                padding: EdgeInsets.all(AppSpacing.md),
                child: SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                ),
              )
            : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
