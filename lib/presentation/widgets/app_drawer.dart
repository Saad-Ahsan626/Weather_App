import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:share_plus/share_plus.dart';
import 'package:weather_app/core/constants/app_strings.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/core/theme/app_dimens.dart';
import 'package:weather_app/core/utils/launcher_icon_service.dart';
import 'package:weather_app/core/utils/room_thermal_model.dart';
import 'package:weather_app/core/utils/temperature.dart';
import 'package:weather_app/data/view_model/scene_view_model.dart';
import 'package:weather_app/data/view_model/temp_unit_view_model.dart';
import 'package:weather_app/data/view_model/weather_view_model.dart';
import 'package:weather_app/presentation/screens/room_temp_screen.dart';
import 'package:weather_app/presentation/screens/saved_cities_screen.dart';
import 'package:weather_app/presentation/widgets/app_icon_picker.dart';

/// Left settings sidebar: a frosted-glass panel, tinted to the current weather
/// scene, with a branded header, grouped setting rows and a version footer.
///
/// The rows below are placeholders that show the design language (section
/// labels, glass leading icons, trailing controls); real options slot into the
/// same sections.
class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scene = ref.watch(homeSceneProvider);
    final double width = (MediaQuery.sizeOf(context).width * 0.82).clamp(
      0.0,
      340.0,
    );

    // A dark base with a hint of the current scene's accent, so the sidebar
    // stays cohesive with the rest of the app while keeping white text legible.
    final Color tintedTop = Color.alphaBlend(
      scene.cardColor.withValues(alpha: 0.4),
      AppColors.secondaryPurple,
    );

    return Drawer(
      backgroundColor: Colors.transparent,
      elevation: 0,
      width: width,
      child: ClipRRect(
        borderRadius: const BorderRadius.horizontal(right: Radius.circular(28)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  tintedTop.withValues(alpha: 0.95),
                  AppColors.backgroundDark.withValues(alpha: 0.97),
                ],
              ),
              border: Border(
                right: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  const _DrawerHeader(),
                  Divider(
                    color: Colors.white.withValues(alpha: 0.1),
                    height: 1,
                    indent: AppSpacing.xl,
                    endIndent: AppSpacing.xl,
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.only(
                        top: AppSpacing.md,
                        bottom: AppSpacing.sm,
                      ),
                      children: [
                        const _SectionLabel(AppStrings.drawerSectionPreferences),
                        const _UnitRow(),
                        // Runtime launcher-icon switch — Android only (uses
                        // manifest activity-aliases toggled over a MethodChannel).
                        if (const LauncherIconService().isSupported)
                          _DrawerTile(
                            icon: Icons.apps_rounded,
                            title: AppStrings.drawerAppIcon,
                            subtitle: AppStrings.drawerAppIconSubtitle,
                            onTap: () {
                              // Close the drawer, then present the picker from the
                              // root navigator so it isn't torn down with the drawer.
                              final rootContext = Navigator.of(
                                context,
                                rootNavigator: true,
                              ).context;
                              Navigator.pop(context);
                              showAppIconPicker(rootContext);
                            },
                          ),
                        const SizedBox(height: AppSpacing.lg),
                        const _SectionLabel(AppStrings.drawerSectionGeneral),
                        _DrawerTile(
                          icon: Icons.calculate_rounded,
                          title: AppStrings.drawerRecalculate,
                          subtitle: AppStrings.drawerRecalculateSubtitle,
                          onTap: () => _recalculate(context, ref),
                        ),
                        _DrawerTile(
                          icon: Icons.location_city_rounded,
                          title: AppStrings.savedCitiesTitle,
                          onTap: () {
                            Navigator.pop(context); // close the drawer first
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const SavedCitiesScreen(),
                              ),
                            );
                          },
                        ),
                        _DrawerTile(
                          icon: Icons.star_rounded,
                          title: AppStrings.drawerRateApp,
                          subtitle: AppStrings.drawerRateAppSubtitle,
                          onTap: _rateApp,
                        ),
                        _DrawerTile(
                          icon: Icons.share_rounded,
                          title: AppStrings.drawerShareApp,
                          subtitle: AppStrings.drawerShareAppSubtitle,
                          onTap: _shareApp,
                        ),
                        _DrawerTile(
                          icon: Icons.info_outline_rounded,
                          title: AppStrings.drawerAbout,
                          subtitle: AppStrings.drawerAboutSubtitle,
                          onTap: () => _showAbout(context),
                        ),
                      ],
                    ),
                  ),
                  const _DrawerFooter(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Reopens the room-temperature calculator for the city currently on screen,
  /// using its live outdoor conditions. The resulting estimate is tagged with
  /// that city so it shows on the same card back on home. Returns to the
  /// existing home screen (which is still underneath) rather than replacing it.
  void _recalculate(BuildContext context, WidgetRef ref) {
    final weather = ref.read(weatherViewModelProvider).asData?.value;
    if (weather == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(AppStrings.weatherNotReady),
          backgroundColor: Colors.redAccent,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }
    Navigator.pop(context); // close the drawer first
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RoomTempScreen(
          cityName: weather.cityName,
          returnToHome: true,
          outdoor: OutdoorConditions(
            currentTemp: weather.temperature,
            highTemp: weather.highTemp,
            lowTemp: weather.lowTemp,
            uvIndex: weather.uvIndex,
            windSpeedKph: weather.windSpeed,
          ),
        ),
      ),
    );
  }

  /// Asks for an in-app rating; falls back to opening the store listing. Both
  /// are no-ops until the app is published, so failures are swallowed.
  Future<void> _rateApp() async {
    final review = InAppReview.instance;
    try {
      if (await review.isAvailable()) {
        await review.requestReview();
      } else {
        await review.openStoreListing();
      }
    } catch (_) {
      // Store not reachable (e.g. not yet published) — nothing to surface.
    }
  }

  Future<void> _shareApp() {
    return SharePlus.instance.share(
      ShareParams(text: AppStrings.shareAppMessage),
    );
  }

  void _showAbout(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: AppStrings.appName,
      applicationVersion: AppStrings.appVersion,
      applicationIcon: const Icon(
        Icons.thermostat_auto_rounded,
        color: AppColors.accentPurple,
        size: 40,
      ),
    );
  }
}

/// Branded header: a glass avatar, the wordmark and the tagline.
class _DrawerHeader extends StatelessWidget {
  const _DrawerHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.xl,
        AppSpacing.xl,
        AppSpacing.lg,
      ),
      child: Row(
        children: [
          Container(
            height: 52,
            width: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primaryPurple, AppColors.accentPurple],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(AppRadii.md),
              border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
              boxShadow: [
                BoxShadow(
                  color: AppColors.accentPurple.withValues(alpha: 0.4),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: const Icon(
              Icons.thermostat_auto_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  AppStrings.appName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  AppStrings.appTagline,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: 12.5,
                    letterSpacing: 0.3,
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

/// Small uppercase group label above a set of rows.
class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.sm,
        AppSpacing.xl,
        AppSpacing.sm,
      ),
      child: Text(
        label,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.45),
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}

/// A tappable settings row: a glass leading icon, a title (+ optional subtitle),
/// and a trailing chevron. Height clears the 44px minimum touch target.
class _DrawerTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  const _DrawerTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              _GlassIcon(icon: icon),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.55),
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: Colors.white.withValues(alpha: 0.35),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The temperature-unit row with an inline °C / °F segmented control.
class _UnitRow extends ConsumerWidget {
  const _UnitRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final TempUnit unit = ref.watch(tempUnitProvider);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          const _GlassIcon(icon: Icons.thermostat_rounded),
          const SizedBox(width: AppSpacing.lg),
          const Expanded(
            child: Text(
              AppStrings.drawerTemperatureUnit,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white,
                fontSize: 15.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          _UnitSegments(current: unit),
        ],
      ),
    );
  }
}

class _UnitSegments extends ConsumerWidget {
  final TempUnit current;
  const _UnitSegments({required this.current});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: TempUnit.values.map((u) {
          final bool selected = u == current;
          return Semantics(
            button: true,
            selected: selected,
            label: u.label,
            child: GestureDetector(
              // Opaque so the whole (min 44px) hit box responds, not just the pill.
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticFeedback.selectionClick();
                ref.read(tempUnitProvider.notifier).setUnit(u);
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Center(
                  child: AnimatedContainer(
                    duration: AppDurations.fast,
                    curve: Curves.easeInOut,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      gradient: selected
                          ? const LinearGradient(
                              colors: [
                                AppColors.primaryPurple,
                                AppColors.accentPurple,
                              ],
                            )
                          : null,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                    child: Text(
                      u.label,
                      style: TextStyle(
                        color: selected
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.6),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// A small frosted square holding a leading icon.
class _GlassIcon extends StatelessWidget {
  final IconData icon;
  const _GlassIcon({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      width: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadii.sm),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Icon(icon, color: Colors.white, size: 20),
    );
  }
}

/// Version footer pinned to the bottom of the sidebar.
class _DrawerFooter extends StatelessWidget {
  const _DrawerFooter();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.md,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      child: Row(
        children: [
          Icon(
            Icons.cloud_outlined,
            size: 15,
            color: Colors.white.withValues(alpha: 0.4),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            AppStrings.appVersion,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.4),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
