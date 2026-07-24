import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weather_app/core/constants/app_strings.dart';
import 'package:weather_app/core/error/app_exception.dart';
import 'package:weather_app/core/theme/app_dimens.dart';
import 'package:weather_app/core/utils/scene_image.dart';
import 'package:weather_app/data/models/city_suggestion.dart';
import 'package:weather_app/data/view_model/saved_cities_view_model.dart';
import 'package:weather_app/data/view_model/weather_view_model.dart';

/// Add-a-city screen opened from the "+" button: a search field with live
/// type-ahead suggestions from WeatherAPI. Picking a suggestion (or submitting
/// a typed name) loads that city and saves it. The saved-cities list lives on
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
  Timer? _debounce;

  // The settled query the suggestion list is built from — updated after a short
  // debounce so we don't hit the API on every keystroke.
  String _query = '';
  bool _isLoading = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() => _query = value.trim());
    });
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
    await _load(query: city, save: city);
  }

  Future<void> _selectSuggestion(CitySuggestion s) async {
    FocusScope.of(context).unfocus();
    // Query + save by "lat,lon" so the exact place the user picked loads, not a
    // same-named city elsewhere.
    await _load(query: s.query, save: s.query);
  }

  /// Loads weather for [query], and on success saves [save] and returns to home.
  Future<void> _load({required String query, required String save}) async {
    setState(() => _isLoading = true);
    final error = await ref
        .read(weatherViewModelProvider.notifier)
        .fetchWeatherForCity(query);
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (error == null) {
      ref.read(savedCitiesProvider.notifier).addCity(save);
      Navigator.pop(context); // back to home, now showing the picked city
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
              cacheWidth: backgroundCacheWidth(context),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                children: [
                  _searchField(),
                  const SizedBox(height: AppSpacing.lg),
                  Expanded(child: _suggestions()),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _suggestions() {
    if (_query.length < 2) return _hint();

    final async = ref.watch(citySearchProvider(_query));
    return async.when(
      loading: () => const Center(
        child: SizedBox(
          height: 26,
          width: 26,
          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
        ),
      ),
      error: (e, _) => _message(asAppException(e).message),
      data: (list) {
        if (list.isEmpty) return _message(AppStrings.searchNoResults);
        return ListView.separated(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (_, i) => _suggestionTile(list[i]),
        );
      },
    );
  }

  Widget _hint() {
    return Center(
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
            style: TextStyle(color: Colors.white54, fontSize: 15, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _message(String text) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white54,
            fontSize: 15,
            height: 1.4,
          ),
        ),
      ),
    );
  }

  Widget _suggestionTile(CitySuggestion s) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _isLoading ? null : () => _selectSuggestion(s),
        borderRadius: BorderRadius.circular(AppRadii.md),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: AppOpacities.scrim),
            borderRadius: BorderRadius.circular(AppRadii.md),
          ),
          child: Row(
            children: [
              const Icon(
                CupertinoIcons.location_solid,
                color: Colors.white54,
                size: 18,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      s.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (s.subtitle.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          s.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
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
      onChanged: _onChanged,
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
