import 'package:flutter/material.dart';
import 'package:weather_app/core/constants/app_strings.dart';

/// The recovery action a failure suggests to the user. The UI maps each one to
/// a concrete button and handler.
enum ErrorAction {
  /// Re-run the failed operation (network/server/unknown issues).
  retry,

  /// Re-run the operation (re-prompts for permission) **and** offer the OS
  /// app-settings page as a fallback. Used when permission was denied on a live
  /// prompt: retrying re-asks, and Settings is the escape hatch for when the OS
  /// stops re-prompting — so the screen can never dead-end.
  retryOrSettings,

  /// Open the OS app-settings page (permission permanently denied).
  openAppSettings,

  /// Open the OS location-services settings page (location turned off).
  openLocationSettings,

  /// No actionable recovery (e.g. a bad city search — the user just edits it).
  none,
}

/// Base type for every failure surfaced to the user. Being a `sealed` class lets
/// the UI switch over the concrete cases exhaustively, and each case carries its
/// own icon, copy, and suggested [action] so error screens stay consistent.
sealed class AppException implements Exception {
  final String title;
  final String message;
  final IconData icon;
  final ErrorAction action;

  const AppException({
    required this.title,
    required this.message,
    required this.icon,
    required this.action,
  });

  @override
  String toString() => '$runtimeType($title: $message)';
}

// --- Connectivity / backend ------------------------------------------------

class NetworkException extends AppException {
  const NetworkException()
    : super(
        title: AppStrings.errNetworkTitle,
        message: AppStrings.errNetworkMessage,
        icon: Icons.wifi_off_rounded,
        action: ErrorAction.retry,
      );
}

class ServerException extends AppException {
  const ServerException()
    : super(
        title: AppStrings.errServerTitle,
        message: AppStrings.errServerMessage,
        icon: Icons.cloud_off_rounded,
        action: ErrorAction.retry,
      );
}

class ApiKeyException extends AppException {
  const ApiKeyException()
    : super(
        title: AppStrings.errConfigTitle,
        message: AppStrings.errConfigMessage,
        icon: Icons.vpn_key_off_rounded,
        action: ErrorAction.none,
      );
}

class CityNotFoundException extends AppException {
  const CityNotFoundException()
    : super(
        title: AppStrings.errCityNotFoundTitle,
        message: AppStrings.errCityNotFoundMessage,
        icon: Icons.search_off_rounded,
        action: ErrorAction.none,
      );
}

// --- Location --------------------------------------------------------------

class LocationServicesDisabledException extends AppException {
  const LocationServicesDisabledException()
    : super(
        title: AppStrings.errLocationOffTitle,
        message: AppStrings.errLocationOffMessage,
        icon: Icons.location_off_rounded,
        action: ErrorAction.openLocationSettings,
      );
}

class LocationPermissionDeniedException extends AppException {
  const LocationPermissionDeniedException()
    : super(
        title: AppStrings.errLocationDeniedTitle,
        message: AppStrings.errLocationDeniedMessage,
        icon: Icons.location_disabled_rounded,
        // Retry re-prompts; Settings is the fallback so a denial is never a
        // dead-end even if the OS won't show the prompt again.
        action: ErrorAction.retryOrSettings,
      );
}

class LocationPermissionPermanentlyDeniedException extends AppException {
  const LocationPermissionPermanentlyDeniedException()
    : super(
        title: AppStrings.errLocationBlockedTitle,
        message: AppStrings.errLocationBlockedMessage,
        icon: Icons.location_off_rounded,
        action: ErrorAction.openAppSettings,
      );
}

class LocationUnavailableException extends AppException {
  const LocationUnavailableException()
    : super(
        title: AppStrings.errLocationUnavailableTitle,
        message: AppStrings.errLocationUnavailableMessage,
        icon: Icons.location_searching_rounded,
        action: ErrorAction.retry,
      );
}

// --- Fallback --------------------------------------------------------------

class UnknownException extends AppException {
  const UnknownException()
    : super(
        title: AppStrings.errUnknownTitle,
        message: AppStrings.errUnknownMessage,
        icon: Icons.error_outline_rounded,
        action: ErrorAction.retry,
      );
}

/// Normalizes any caught object into an [AppException] so the UI never has to
/// deal with a raw `Object` error.
AppException asAppException(Object error) =>
    error is AppException ? error : const UnknownException();
