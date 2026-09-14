import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The selectable launcher icons. Each maps to a manifest `<activity-alias>`
/// (see AndroidManifest.xml / MainActivity.kt) and a bundled preview asset.
/// [LauncherIcon.four] is the shipped default (alias `IconDefault`).
enum LauncherIcon {
  four('IconDefault', 'assets/logo/4.webp', 'Default'),
  one('Icon1', 'assets/logo/1.webp', 'Alternate 1'),
  two('Icon2', 'assets/logo/2.webp', 'Alternate 2'),
  three('Icon3', 'assets/logo/3.webp', 'Alternate 3');

  const LauncherIcon(this.alias, this.asset, this.label);

  /// Manifest activity-alias name (relative to the package).
  final String alias;

  /// Bundled preview image shown in the picker.
  final String asset;

  /// Human-readable name shown under the preview.
  final String label;

  static LauncherIcon fromAlias(String? alias) => LauncherIcon.values.firstWhere(
    (i) => i.alias == alias,
    orElse: () => LauncherIcon.four,
  );
}

/// Switches the Android home-screen (launcher) icon at runtime by enabling one
/// `<activity-alias>` and disabling the rest, via a platform MethodChannel.
///
/// Android only. Changing the icon makes the OS relaunch the app (it kills the
/// process to repaint the launcher), so callers should warn the user first.
/// On non-Android platforms every call is a safe no-op.
class LauncherIconService {
  const LauncherIconService();

  static const MethodChannel _channel = MethodChannel('app/launcher_icon');

  bool get isSupported => !kIsWeb && Platform.isAndroid;

  /// The icon currently enabled, or [LauncherIcon.four] if it can't be read
  /// (unsupported platform, or nothing explicitly set yet).
  Future<LauncherIcon> current() async {
    if (!isSupported) return LauncherIcon.four;
    try {
      final alias = await _channel.invokeMethod<String>('getIcon');
      return LauncherIcon.fromAlias(alias);
    } catch (_) {
      return LauncherIcon.four;
    }
  }

  /// Enables [icon]'s alias and disables the others. Returns true on success.
  /// The app is typically relaunched by the OS shortly after this resolves.
  Future<bool> set(LauncherIcon icon) async {
    if (!isSupported) return false;
    try {
      final ok = await _channel.invokeMethod<bool>('setIcon', {
        'alias': icon.alias,
      });
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }
}
