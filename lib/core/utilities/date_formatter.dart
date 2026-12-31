/// Utility for formatting dates and timestamps in a human-readable format.
class DateFormatter {
  /// Formats [timestamp] relative to [now], which defaults to the current time.
  ///
  /// Returns "Today at HH:MM", "Yesterday", "N days ago" within the last week,
  /// and "DD/MM/YYYY" otherwise. Days are calendar days, not 24-hour periods.
  static String formatTimestamp(DateTime timestamp, {DateTime? now}) {
    final today = now ?? DateTime.now();
    // UTC days are always 24 hours long, unlike local ones.
    final days = DateTime.utc(today.year, today.month, today.day)
        .difference(DateTime.utc(timestamp.year, timestamp.month, timestamp.day))
        .inDays;

    String two(int value) => value.toString().padLeft(2, '0');

    return switch (days) {
      0 => 'Today at ${two(timestamp.hour)}:${two(timestamp.minute)}',
      1 => 'Yesterday',
      > 1 && < 7 => '$days days ago',
      _ => '${two(timestamp.day)}/${two(timestamp.month)}/${timestamp.year}',
    };
  }
}
