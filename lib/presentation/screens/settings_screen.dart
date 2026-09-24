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
import 'package:weather_app/core/utils/scene_image.dart';
import 'package:weather_app/core/utils/temperature.dart';
import 'package:weather_app/data/view_model/app_version_view_model.dart';
import 'package:weather_app/data/view_model/scene_view_model.dart';
import 'package:weather_app/data/view_model/temp_unit_view_model.dart';
import 'package:weather_app/data/view_model/weather_view_model.dart';
import 'package:weather_app/presentation/screens/privacy_policy_screen.dart';
import 'package:weather_app/presentation/screens/room_temp_screen.dart';
import 'package:weather_app/presentation/widgets/app_icon_picker.dart';
import 'package:weather_app/presentation/widgets/weather_credit.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scene = ref.watch(homeSceneProvider);
    final Color tintedTop = Color.alphaBlend(
      scene.cardColor.withValues(alpha: 0.4),
      AppColors.secondaryPurple,
    );

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text('Settings', style: TextStyle(color: Colors.white)),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/background.jpg',
              fit: BoxFit.cover,
              cacheWidth: backgroundCacheWidth(context),
              errorBuilder: (context, error, stackTrace) =>
                  const ColoredBox(color: AppColors.backgroundDark),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    tintedTop.withValues(alpha: 0.85),
                    AppColors.backgroundDark.withValues(alpha: 0.95),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                const _SettingsHeader(),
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
                      if (const LauncherIconService().isSupported)
                        _SettingsTile(
                          icon: Icons.apps_rounded,
                          title: AppStrings.drawerAppIcon,
                          subtitle: AppStrings.drawerAppIconSubtitle,
                          onTap: () {
                            showAppIconPicker(context);
                          },
                        ),
                      const SizedBox(height: AppSpacing.lg),
                      const _SectionLabel(AppStrings.drawerSectionGeneral),
                      _SettingsTile(
                        icon: Icons.calculate_rounded,
                        title: AppStrings.drawerRecalculate,
                        subtitle: AppStrings.drawerRecalculateSubtitle,
                        onTap: () => _recalculate(context, ref),
                      ),
                      _SettingsTile(
                        icon: Icons.star_rounded,
                        title: AppStrings.drawerRateApp,
                        subtitle: AppStrings.drawerRateAppSubtitle,
                        onTap: _rateApp,
                      ),
                      _SettingsTile(
                        icon: Icons.share_rounded,
                        title: AppStrings.drawerShareApp,
                        subtitle: AppStrings.drawerShareAppSubtitle,
                        onTap: _shareApp,
                      ),
                      _SettingsTile(
                        icon: Icons.privacy_tip_outlined,
                        title: AppStrings.drawerPrivacy,
                        subtitle: AppStrings.drawerPrivacySubtitle,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const PrivacyPolicyScreen(),
                          ),
                        ),
                      ),
                      _SettingsTile(
                        icon: Icons.info_outline_rounded,
                        title: AppStrings.drawerAbout,
                        subtitle: AppStrings.drawerAboutSubtitle,
                        onTap: () => _showAbout(context, ref),
                      ),
                    ],
                  ),
                ),
                const _SettingsFooter(),
              ],
            ),
          ),
        ],
      ),
    );
  }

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

  /// Opens the store listing. Deliberately NOT the in-app review flow: Google
  /// asks that it never be triggered from a button, and its quota means a tap
  /// would often do nothing at all.
  Future<void> _rateApp() async {
    try {
      await InAppReview.instance.openStoreListing();
    } catch (_) {
      // Nothing useful to say if the store can't be opened.
    }
  }

  Future<void> _shareApp() {
    return SharePlus.instance.share(
      ShareParams(text: AppStrings.shareAppMessage),
    );
  }

  void _showAbout(BuildContext context, WidgetRef ref) {
    showAboutDialog(
      context: context,
      applicationName: AppStrings.appName,
      applicationVersion: ref.read(appVersionProvider).asData?.value,
      applicationIcon: const Icon(
        Icons.thermostat_auto_rounded,
        color: AppColors.accentPurple,
        size: 40,
      ),
    );
  }
}

class _SettingsHeader extends StatelessWidget {
  const _SettingsHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.md,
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

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  const _SettingsTile({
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

class _SettingsFooter extends ConsumerWidget {
  const _SettingsFooter();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Blank until the platform answers (a moment at most), rather than a guess.
    final String version = ref.watch(appVersionProvider).asData?.value ?? '';
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.md,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                Icons.cloud_outlined,
                size: 15,
                color: Colors.white.withValues(alpha: 0.4),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                version,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.4),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          // Required credit for the weather source (WeatherAPI's terms).
          Padding(
            padding: const EdgeInsets.only(left: 15),
            child: WeatherCredit(color: Colors.white.withValues(alpha: 0.4)),
          ),
        ],
      ),
    );
  }
}
