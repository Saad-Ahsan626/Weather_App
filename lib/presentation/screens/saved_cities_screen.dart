import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weather_app/core/constants/app_strings.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/core/theme/app_dimens.dart';
import 'package:weather_app/core/utils/scene_image.dart';
import 'package:weather_app/core/utils/temperature.dart';
import 'package:weather_app/data/models/weather_model.dart';
import 'package:weather_app/data/view_model/saved_cities_view_model.dart';
import 'package:weather_app/data/view_model/temp_unit_view_model.dart';
import 'package:weather_app/data/view_model/weather_view_model.dart';
import 'package:weather_app/presentation/widgets/weather_asset_icon.dart';

// Card geometry and palette, matching the reference "purple beam" cards.
const double _kCardHeight = 150;
const double _kCardRadius = 26;
const List<Color> _cardGradient = [Color(0xFF6B4FC6), Color(0xFF47309C)];

/// Saved-cities list matching the reference design: one gradient card per city
/// showing its live temperature, day range, "City, Country" label, and a big
/// condition icon. View-only — adding cities happens on the search screen
/// (via the "+" button), and swiping a card away deletes it.
class SavedCitiesScreen extends ConsumerStatefulWidget {
  const SavedCitiesScreen({super.key});

  @override
  ConsumerState<SavedCitiesScreen> createState() => _SavedCitiesScreenState();
}

class _SavedCitiesScreenState extends ConsumerState<SavedCitiesScreen> {
  // Guards double-taps: one city load at a time, with a blocking overlay.
  bool _opening = false;

  Future<void> _openCity(String city) async {
    if (_opening) return;
    setState(() => _opening = true);
    final error = await ref
        .read(weatherViewModelProvider.notifier)
        .fetchWeatherForCity(city);
    if (!mounted) return;
    setState(() => _opening = false);
    if (error == null) {
      Navigator.pop(context); // back to home, now showing this city
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: Colors.redAccent,
          duration: const Duration(seconds: 2),
        ),
      );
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
          AppStrings.savedCitiesTitle,
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: Stack(
        children: [
          // Same full-screen backdrop as the search screen.
          Positioned.fill(
            child: Image.asset(
              'assets/images/background.png',
              fit: BoxFit.cover,
              cacheWidth: backgroundCacheWidth(context),
              errorBuilder: (context, error, stackTrace) =>
                  const ColoredBox(color: AppColors.backgroundDark),
            ),
          ),
          SafeArea(
            child: savedCities.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(AppSpacing.xl),
                      child: Text(
                        AppStrings.noSavedCities,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white70, fontSize: 16),
                      ),
                    ),
                  )
                : ReorderableListView.builder(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    // Reordering is a long-press on the card itself (see
                    // _SavedCityCard), so the default handles stay off and the
                    // tile keeps its tap-to-open and swipe-to-delete gestures.
                    buildDefaultDragHandles: false,
                    itemCount: savedCities.length,
                    onReorder: (oldIndex, newIndex) => ref
                        .read(savedCitiesProvider.notifier)
                        .reorder(oldIndex, newIndex),
                    itemBuilder: (_, index) => Padding(
                      key: ValueKey(savedCities[index]),
                      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                      child: _SavedCityCard(
                        city: savedCities[index],
                        index: index,
                        onOpen: _openCity,
                      ),
                    ),
                  ),
          ),
          // While a tapped city loads, block further input and show progress.
          if (_opening)
            Positioned.fill(
              child: ColoredBox(
                color: Colors.black.withValues(alpha: 0.35),
                child: const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One saved-city card: big temperature + day range + "City, Country" on the
/// left, the condition icon and label on the right, over a purple gradient.
class _SavedCityCard extends ConsumerWidget {
  final String city;
  final int index;
  final ValueChanged<String> onOpen;

  const _SavedCityCard({
    required this.city,
    required this.index,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weatherAsync = ref.watch(savedCityWeatherProvider(city));
    final unit = ref.watch(tempUnitProvider);

    // Deleting a saved city is destructive and easy to trigger by accident, so
    // it confirms with a haptic + an "Undo" SnackBar that restores the city to
    // its original slot. Shared between the swipe and the screen-reader action.
    void handleRemove() {
      final notifier = ref.read(savedCitiesProvider.notifier);
      notifier.removeCity(city);
      final messenger = ScaffoldMessenger.of(context);
      messenger.clearSnackBars();
      messenger.showSnackBar(
        SnackBar(
          content: Text(AppStrings.savedCityRemoved(city)),
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: AppStrings.undoAction,
            onPressed: () => notifier.insertCity(city, index),
          ),
        ),
      );
    }

    return Dismissible(
      key: ValueKey('dismiss-$city'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.xl),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(_kCardRadius),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) {
        HapticFeedback.mediumImpact();
        handleRemove();
      },
      child: Semantics(
        button: true,
        label: 'Open $city',
        // Swipe-to-delete isn't reachable by a screen reader; expose it as a
        // semantic action too (which also offers the same Undo).
        onDismiss: handleRemove,
        // Long-press anywhere on the card to reorder; a tap opens, a swipe
        // deletes — so there's no visible drag handle cluttering the design.
        child: ReorderableDelayedDragStartListener(
          index: index,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            // A failed card retries its own fetch on tap instead of opening.
            onTap: weatherAsync.hasError
                ? () => ref.invalidate(savedCityWeatherProvider(city))
                : () => onOpen(city),
            child: Container(
              height: _kCardHeight,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: _cardGradient,
                ),
                borderRadius: BorderRadius.circular(_kCardRadius),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(_kCardRadius),
                child: Stack(
                  children: [
                    // Lighter beam from the top-left and a glow behind the icon.
                    const Positioned.fill(
                      child: CustomPaint(painter: _BeamPainter()),
                    ),
                    Positioned.fill(
                      child: weatherAsync.when(
                        loading: () => const Center(
                          child: SizedBox(
                            height: 24,
                            width: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          ),
                        ),
                        error: (_, _) => Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 26),
                          child: _ErrorContent(city: city),
                        ),
                        data: (weather) =>
                            _CardContent(weather: weather, unit: unit),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Paints the card's lighter "spotlight" beam fanning from the top-left corner
/// toward the icon, plus a soft radial glow behind the icon — the depth cues
/// from the reference design.
class _BeamPainter extends CustomPainter {
  const _BeamPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // Wide beam.
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(w * 0.74, 0)
        ..lineTo(w * 0.46, h)
        ..lineTo(0, h * 0.52)
        ..close(),
      Paint()..color = Colors.white.withValues(alpha: 0.06),
    );

    // Tighter inner streak for the double-edge look.
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(w * 0.5, 0)
        ..lineTo(w * 0.3, h)
        ..lineTo(0, h * 0.34)
        ..close(),
      Paint()..color = Colors.white.withValues(alpha: 0.05),
    );

    // Glow behind the icon (upper-right).
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: 0.16),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(
          Rect.fromCircle(center: Offset(w * 0.78, h * 0.4), radius: w * 0.34),
        ),
    );
  }

  @override
  bool shouldRepaint(_BeamPainter oldDelegate) => false;
}

/// Content on the card: big temperature at the top-left, day range and place
/// beneath it, and the large condition icon with its label on the right.
class _CardContent extends StatelessWidget {
  final WeatherModel weather;
  final TempUnit unit;

  const _CardContent({required this.weather, required this.unit});

  @override
  Widget build(BuildContext context) {
    final String place = [
      weather.cityName,
      weather.country,
    ].where((s) => s.isNotEmpty).join(', ');

    return Padding(
      padding: const EdgeInsets.fromLTRB(26, 18, 18, 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Left: big temperature at the top, day range + place at the bottom.
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    formatTemp(weather.temperature, unit),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 56,
                      fontWeight: FontWeight.w600,
                      height: 1.0,
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'H:${formatTemp(weather.highTemp, unit)}  '
                      'L:${formatTemp(weather.lowTemp, unit)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.6),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      place,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          // Right: large condition icon with its label beneath it.
          SizedBox(
            width: 124,
            child: Column(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: WeatherAssetIcon(path: weather.iconPath),
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    weather.weatherCondition,
                    maxLines: 1,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorContent extends StatelessWidget {
  final String city;
  const _ErrorContent({required this.city});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                city,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                AppStrings.savedCityLoadFailed,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        Icon(
          Icons.refresh_rounded,
          color: Colors.white.withValues(alpha: 0.8),
        ),
      ],
    );
  }
}
