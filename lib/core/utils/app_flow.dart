/// Tiny cross-cutting flag for where the user is in the app's lifecycle.
///
/// The "reopen from background restarts at the splash" behaviour (see
/// `main.dart`) must only apply once the user has cleared the initial
/// splash → onboarding → location-gate setup and reached the main app.
/// Otherwise the system permission dialog / Settings round-trips that the gate
/// relies on would look like a backgrounding and bounce the flow back to the
/// splash mid-prompt — so the location message could never settle on screen.
class AppFlow {
  AppFlow._();

  /// `true` once the room-temperature screen (the first post-gate screen) has
  /// been reached. Reset to `false` at the splash and on a background restart.
  static bool inMainApp = false;
}
