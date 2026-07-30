import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:weather_app/core/constants/app_strings.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/core/theme/app_dimens.dart';
import 'package:weather_app/core/utils/launcher_icon_service.dart';

/// Opens the app-icon picker as a modal bottom sheet (Android only — the caller
/// should gate on [LauncherIconService.isSupported]).
Future<void> showAppIconPicker(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => const _AppIconPickerSheet(),
  );
}

/// Bottom sheet that previews the selectable launcher icons and, after a
/// confirmation, swaps the home-screen icon via [LauncherIconService].
class _AppIconPickerSheet extends StatefulWidget {
  const _AppIconPickerSheet();

  @override
  State<_AppIconPickerSheet> createState() => _AppIconPickerSheetState();
}

class _AppIconPickerSheetState extends State<_AppIconPickerSheet> {
  static const LauncherIconService _service = LauncherIconService();

  LauncherIcon _current = LauncherIcon.four;
  bool _loading = true;

  // Show the default first, then the alternates.
  static const List<LauncherIcon> _icons = [
    LauncherIcon.four,
    LauncherIcon.one,
    LauncherIcon.two,
    LauncherIcon.three,
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final icon = await _service.current();
    if (!mounted) return;
    setState(() {
      _current = icon;
      _loading = false;
    });
  }

  Future<void> _onSelect(LauncherIcon icon) async {
    if (icon == _current) return;
    HapticFeedback.selectionClick();

    final confirmed = await _confirm();
    if (confirmed != true || !mounted) return;

    // Capture the app-level messenger before popping, so the (best-effort)
    // feedback survives this sheet closing — though on success the OS usually
    // relaunches the app before it can be seen.
    final messenger = ScaffoldMessenger.of(context);
    final ok = await _service.set(icon);
    if (!mounted) return;
    Navigator.of(context).pop();
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text(ok ? AppStrings.appIconApplied : AppStrings.appIconFailed),
        backgroundColor: ok ? null : Colors.redAccent,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<bool?> _confirm() {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.secondaryPurple,
        title: const Text(
          AppStrings.appIconConfirmTitle,
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
        ),
        content: const Text(
          AppStrings.appIconConfirmMessage,
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(
              AppStrings.actionCancel,
              style: TextStyle(color: Colors.white70),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              AppStrings.appIconActionChange,
              style: TextStyle(
                color: AppColors.rainBlue,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.backgroundDark, AppColors.secondaryPurple],
          ),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.md,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                height: 5,
                width: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const Text(
              AppStrings.appIconSheetTitle,
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              AppStrings.appIconSheetSubtitle,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 13.5,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            if (_loading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(AppSpacing.xl),
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              )
            else
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: AppSpacing.lg,
                crossAxisSpacing: AppSpacing.lg,
                childAspectRatio: 2.4,
                children: [
                  for (final icon in _icons)
                    _IconChoice(
                      icon: icon,
                      selected: icon == _current,
                      isDefault: icon == LauncherIcon.four,
                      onTap: () => _onSelect(icon),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _IconChoice extends StatelessWidget {
  final LauncherIcon icon;
  final bool selected;
  final bool isDefault;
  final VoidCallback onTap;

  const _IconChoice({
    required this.icon,
    required this.selected,
    required this.isDefault,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color border = selected
        ? AppColors.rainBlue
        : Colors.white.withValues(alpha: 0.14);
    return Semantics(
      button: true,
      selected: selected,
      label: '${icon.label} app icon',
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: selected ? 0.10 : 0.05),
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(color: border, width: selected ? 2 : 1),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadii.sm),
                child: Image.asset(
                  icon.asset,
                  height: 52,
                  width: 52,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    height: 52,
                    width: 52,
                    color: AppColors.primaryPurple,
                    child: const Icon(Icons.image_not_supported, size: 20),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      icon.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (isDefault) ...[
                      const SizedBox(height: 2),
                      Text(
                        AppStrings.appIconDefaultBadge,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.5),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (selected)
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.rainBlue,
                  size: 20,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
