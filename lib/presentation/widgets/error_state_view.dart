import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:weather_app/core/constants/app_strings.dart';
import 'package:weather_app/core/error/app_exception.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/core/theme/app_dimens.dart';

/// Full-content error state. Turns any [error] into a consistent panel with an
/// icon, a clear title/message, and the recovery action the failure calls for
/// (retry, open app settings, or open location settings). A secondary "Try
/// Again" is offered alongside settings actions so the user can re-check after
/// changing a system setting.
class ErrorStateView extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;

  const ErrorStateView({super.key, required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final AppException failure = asAppException(error);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              failure.icon,
              color: Colors.white.withValues(alpha: AppOpacities.subtleText),
              size: 56,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              failure.title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textWhite,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              failure.message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: AppOpacities.subtleText),
                fontSize: 15,
                height: 1.4,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            ..._buildActions(failure),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildActions(AppException failure) {
    switch (failure.action) {
      case ErrorAction.retry:
        return [_primaryButton(AppStrings.actionRetry, onRetry)];
      case ErrorAction.retryOrSettings:
        return [
          _primaryButton(AppStrings.actionRetry, onRetry),
          const SizedBox(height: AppSpacing.sm),
          _secondaryButton(
            AppStrings.actionOpenSettings,
            () => Geolocator.openAppSettings(),
          ),
        ];
      case ErrorAction.openAppSettings:
        return [
          _primaryButton(
            AppStrings.actionOpenSettings,
            () => Geolocator.openAppSettings(),
          ),
          const SizedBox(height: AppSpacing.sm),
          _secondaryButton(AppStrings.actionRetry, onRetry),
        ];
      case ErrorAction.openLocationSettings:
        return [
          _primaryButton(
            AppStrings.actionOpenLocationSettings,
            () => Geolocator.openLocationSettings(),
          ),
          const SizedBox(height: AppSpacing.sm),
          _secondaryButton(AppStrings.actionRetry, onRetry),
        ];
      case ErrorAction.none:
        return const [];
    }
  }

  Widget _primaryButton(String label, VoidCallback onPressed) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.accentPurple,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xxl,
          vertical: AppSpacing.md,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.sm),
        ),
      ),
      onPressed: onPressed,
      child: Text(
        label,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _secondaryButton(String label, VoidCallback onPressed) {
    return TextButton(
      onPressed: onPressed,
      child: Text(
        label,
        style: const TextStyle(color: Colors.white70, fontSize: 15),
      ),
    );
  }
}
