import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:weather_app/core/constants/app_strings.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/core/utils/temperature.dart';
import 'package:weather_app/data/models/weather_model.dart';
import 'package:weather_app/presentation/widgets/hourly_badge.dart';
import 'package:weather_app/presentation/widgets/weather_asset_icon.dart';
import 'package:weather_app/presentation/widgets/weekly_badge.dart';

/// The Hourly/Weekly toggle plus the horizontal forecast strip.
///
/// The selected-tab state lives here (not on the parent screen) so tapping the
/// toggle rebuilds only this subtree — not the full-screen background image and
/// the expensive [BackdropFilter] blur behind the draggable sheet.
class ForecastSection extends StatefulWidget {
  final WeatherModel weather;
  final TempUnit unit;

  const ForecastSection({super.key, required this.weather, required this.unit});

  @override
  State<ForecastSection> createState() => _ForecastSectionState();
}

class _ForecastSectionState extends State<ForecastSection> {
  bool _isHourlySelected = true;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Flexible so the two labels shrink-to-fit instead of overflowing
              // the row on narrow screens / large text scales.
              Flexible(
                child: _ToggleLabel(
                  text: AppStrings.hourlyForecast,
                  selected: _isHourlySelected,
                  onTap: () => setState(() => _isHourlySelected = true),
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: _ToggleLabel(
                  text: AppStrings.weeklyForecast,
                  selected: !_isHourlySelected,
                  onTap: () => setState(() => _isHourlySelected = false),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Divider(color: Colors.white.withValues(alpha: 0.2), thickness: 1),
        const SizedBox(height: 20),
        // Clamp text scaling on the fixed-height forecast strip so the badges
        // stay tidy and can't overflow their 160px row at large accessibility
        // text sizes.
        MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.15,
          child: SizedBox(
            height: 160,
            child: _isHourlySelected ? _buildHourly() : _buildWeekly(),
          ),
        ),
      ],
    );
  }

  Widget _buildHourly() {
    final hours = widget.weather.hourlyForecast;
    return ListView.builder(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: hours.length,
      itemBuilder: (context, index) {
        final hourData = hours[index];
        return Padding(
          key: ValueKey('hour-${hourData.hour}-${hourData.amPm}'),
          padding: const EdgeInsets.only(right: 12.0),
          child: HourlyBadge(
            hour: hourData.hour,
            amPm: hourData.amPm,
            temperature: formatTemp(hourData.temperature, widget.unit),
            chanceOfRain: hourData.chanceOfRain,
            icon: WeatherAssetIcon(path: hourData.iconPath),
            isActive: hourData.isActive,
          ),
        );
      },
    );
  }

  Widget _buildWeekly() {
    final days = widget.weather.weeklyForecast;
    return ListView.builder(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: days.length,
      itemBuilder: (context, index) {
        final dayData = days[index];
        return Padding(
          key: ValueKey('day-${dayData.day}'),
          padding: const EdgeInsets.only(right: 12.0),
          child: WeeklyBadge(
            day: dayData.day,
            temperature: formatTemp(dayData.temperature, widget.unit),
            chanceOfRain: dayData.chanceOfRain,
            icon: WeatherAssetIcon(path: dayData.iconPath),
            isActive: dayData.isActive,
          ),
        );
      },
    );
  }
}

class _ToggleLabel extends StatelessWidget {
  final String text;
  final bool selected;
  final VoidCallback onTap;

  const _ToggleLabel({
    required this.text,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: text,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        // Opaque + vertical padding so the tab has a comfortable (>=44px) hit
        // area rather than just the text glyphs.
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 13),
          // scaleDown keeps the full label but shrinks it to fit its (Flexible)
          // slot rather than overflowing.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              text,
              maxLines: 1,
              style: TextStyle(
                color: selected
                    ? AppColors.textWhite
                    : AppColors.textWhite.withValues(alpha: 0.6),
                fontSize: 16,
                fontWeight: selected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
