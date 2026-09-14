/// Compact age of a data snapshot for "Updated …" labels: "just now", "5m ago",
/// "3h ago", "2d ago". A timestamp in the future (e.g. after a device clock
/// change) reads as "just now".
String formatDataAge(DateTime savedAt, {DateTime? now}) {
  final Duration age = (now ?? DateTime.now()).difference(savedAt);
  if (age.inMinutes < 1) return 'just now';
  if (age.inHours < 1) return '${age.inMinutes}m ago';
  if (age.inDays < 1) return '${age.inHours}h ago';
  return '${age.inDays}d ago';
}
