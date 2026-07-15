/// Whether [now] (default: the current moment) falls in daytime hours.
///
/// Daytime is treated as 06:00–17:59 on the **device's local clock**, so the
/// splash can pick a day- or night-themed look instantly on launch.
bool isDaytime([DateTime? now]) {
  final int hour = (now ?? DateTime.now()).hour;
  return hour >= 6 && hour < 18;
}
