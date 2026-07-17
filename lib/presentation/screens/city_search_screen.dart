import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weather_app/core/constants/app_strings.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/core/theme/app_dimens.dart';
import 'package:weather_app/core/utils/temperature.dart';
import 'package:weather_app/data/view_model/saved_cities_view_model.dart';
import 'package:weather_app/data/view_model/temp_unit_view_model.dart';
import 'package:weather_app/data/view_model/weather_view_model.dart';
import 'package:weather_app/presentation/widgets/glass_container.dart';

/// City management screen matching the Figma "Search for a city or airport"
/// design: a search field at the top, the user's saved cities below, and a
/// unit switch in the overflow menu. Replaces the old add-city bottom sheet.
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

  Future<void> _openSavedCity(String city) async {
    final error = await ref
        .read(weatherViewModelProvider.notifier)
        .fetchWeatherForCity(city);
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context);
    } else {
      _showError(error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final savedCities = ref.watch(savedCitiesProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          AppStrings.searchTitle,
          style: TextStyle(color: Colors.white),
        ),
        actions: [
          PopupMenuButton<TempUnit>(
            icon: const Icon(Icons.more_horiz, color: Colors.white),
            onSelected: (u) => ref.read(tempUnitProvider.notifier).setUnit(u),
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: TempUnit.celsius,
                child: Text(AppStrings.unitCelsius),
              ),
              PopupMenuItem(
                value: TempUnit.fahrenheit,
                child: Text(AppStrings.unitFahrenheit),
              ),
            ],
          ),
        ],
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
                    child: savedCities.isEmpty
                        ? const Center(
                            child: Text(
                              AppStrings.noSavedCities,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 16,
                              ),
                            ),
                          )
                        : ListView.separated(
                            itemCount: savedCities.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: AppSpacing.md),
                            itemBuilder: (_, index) =>
                                _cityTile(savedCities[index]),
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

  Widget _cityTile(String city) {
    final display = city
        .split(' ')
        .map(
          (word) => word.isEmpty
              ? ''
              : '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}',
        )
        .join(' ');

    return Dismissible(
      key: ValueKey(city),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.xl),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) =>
          ref.read(savedCitiesProvider.notifier).removeCity(city),
      child: Semantics(
        button: true,
        label: 'Open $display',
        // Swipe-to-delete isn't reachable by a screen reader; expose it as a
        // semantic action too.
        onDismiss: () =>
            ref.read(savedCitiesProvider.notifier).removeCity(city),
        child: GestureDetector(
          onTap: () => _openSavedCity(city),
          child: GlassContainer(
            borderRadius: AppRadii.md,
            padding: const EdgeInsets.all(AppSpacing.xl),
            color: AppColors.secondaryPurple.withValues(alpha: 0.5),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Expanded + ellipsis so a very long city name can't push the
                // chevron off the tile.
                Expanded(
                  child: Text(
                    display,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                const Icon(Icons.chevron_right, color: Colors.white),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
