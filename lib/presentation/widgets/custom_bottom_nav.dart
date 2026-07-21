import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weather_app/core/constants/app_strings.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/data/view_model/scene_view_model.dart';
import 'package:weather_app/data/view_model/weather_view_model.dart';
import 'package:weather_app/presentation/screens/city_search_screen.dart';
import 'package:weather_app/presentation/screens/saved_cities_screen.dart';

// Bar geometry. The flat surface starts at [_kSurfaceTop]; the middle rises in
// a gentle curve up to [_kBumpPeak]. The center button sits inline with the
// side icons (its center on the same line), tucked just under that curve.
const double _kNavHeight = 94;
const double _kSurfaceTop = 42; // flat bar top edge
const double _kBumpPeak = 22; // highest point of the center curve
const double _kBumpHalfWidth = 66; // half the curve's footprint
const double _kButtonSize = 52;

/// Bottom bar for the home screen: a location button (return to the home city)
/// on the left, an add-a-city "+" raised in a curved cradle in the centre, and
/// saved cities on the right. The surface is tinted from the current weather
/// scene so it dresses itself for every scene like the rest of the home screen.
class CustomBottomNav extends ConsumerWidget {
  const CustomBottomNav({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scene = ref.watch(homeSceneProvider);

    return SizedBox(
      height: _kNavHeight,
      width: double.infinity,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _NavSurfacePainter(
                fill: scene.cardColor.withValues(alpha: 0.45),
                stroke: Colors.white.withValues(alpha: 0.18),
              ),
            ),
          ),
          // Side buttons live on the flat part of the surface; the SizedBox in
          // the middle reserves the bump for the center button.
          Positioned.fill(
            top: _kSurfaceTop,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.place_outlined,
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
                const SizedBox(width: 72),
                IconButton(
                  icon: const Icon(
                    CupertinoIcons.list_bullet,
                    color: AppColors.textWhite,
                    size: 26,
                  ),
                  tooltip: AppStrings.tooltipSavedCities,
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SavedCitiesScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Center "+" button: horizontally centered and raised slightly above
          // the side icons' line, nestled just under the gentle center curve.
          Positioned(
            top: _kSurfaceTop - 8,
            left: 0,
            right: 0,
            child: Center(
              child: Semantics(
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
                    height: _kButtonSize,
                    width: _kButtonSize,
                    decoration: BoxDecoration(
                      color: AppColors.textWhite,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryPurple.withValues(alpha: 0.5),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const Icon(
                      CupertinoIcons.add,
                      color: AppColors.primaryPurple,
                      size: 30,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Paints the bar surface: flat on the sides with a smooth hill in the middle
/// that rises under the center button, plus a hairline along the top edge.
class _NavSurfacePainter extends CustomPainter {
  final Color fill;
  final Color stroke;

  const _NavSurfacePainter({required this.fill, required this.stroke});

  Path _topEdge(Size size) {
    final double cx = size.width / 2;
    const double hw = _kBumpHalfWidth;
    // A smooth symmetric hill: flat, ease up to the crown at [cx], ease back
    // down. The control points are mirrored so both shoulders match.
    return Path()
      ..moveTo(0, _kSurfaceTop)
      ..lineTo(cx - hw, _kSurfaceTop)
      ..cubicTo(
        cx - hw + 22,
        _kSurfaceTop,
        cx - 34,
        _kBumpPeak,
        cx,
        _kBumpPeak,
      )
      ..cubicTo(
        cx + 34,
        _kBumpPeak,
        cx + hw - 22,
        _kSurfaceTop,
        cx + hw,
        _kSurfaceTop,
      )
      ..lineTo(size.width, _kSurfaceTop);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final Path surface = _topEdge(size)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(surface, Paint()..color = fill);

    canvas.drawPath(
      _topEdge(size),
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_NavSurfacePainter oldDelegate) =>
      oldDelegate.fill != fill || oldDelegate.stroke != stroke;
}
