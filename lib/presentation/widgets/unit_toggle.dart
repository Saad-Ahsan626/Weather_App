import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/core/theme/app_dimens.dart';
import 'package:weather_app/core/utils/temperature.dart';
import 'package:weather_app/data/view_model/temp_unit_view_model.dart';

/// Compact segmented control for switching between °C and °F. The choice is
/// persisted, so it sticks across launches.
class UnitToggle extends ConsumerWidget {
  const UnitToggle({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unit = ref.watch(tempUnitProvider);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: AppOpacities.scrim),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(
          color: Colors.white.withValues(alpha: AppOpacities.glassBorder),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [for (final u in TempUnit.values) _segment(ref, unit, u)],
      ),
    );
  }

  Widget _segment(WidgetRef ref, TempUnit current, TempUnit unit) {
    final selected = current == unit;
    return GestureDetector(
      // Opaque so the whole (min 44px) hit box is tappable, not just the pill.
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        ref.read(tempUnitProvider.notifier).setUnit(unit);
      },
      // Keep the pill its compact visual size but give it a ≥44px tap target.
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Center(
          child: AnimatedContainer(
            duration: AppDurations.fast,
            curve: Curves.easeInOut,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: selected ? AppColors.primaryPurple : Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadii.pill),
            ),
            child: Text(
              unit.label,
              style: TextStyle(
                color: selected ? Colors.white : Colors.white70,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
