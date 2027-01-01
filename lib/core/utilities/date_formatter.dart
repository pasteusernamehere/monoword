import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';

/// Utility for formatting dates and timestamps in a human-readable format.
class DateFormatter {
  /// Formats [timestamp] relative to [now], which defaults to the current time.
  ///
  /// Returns the time for today, "Yesterday", "N days ago" within the last
  /// week, and the date otherwise. Days are calendar days, not 24-hour periods.
  /// The order of the date is that of [dates]; [use24Hours] is the setting of
  /// the device, which may differ from what is usual in the language.
  static String formatTimestamp(
    DateTime timestamp, {
    required AppLocalizations l10n,
    required MaterialLocalizations dates,
    required bool use24Hours,
    DateTime? now,
  }) {
    final today = now ?? DateTime.now();
    // UTC days are always 24 hours long, unlike local ones.
    final days = DateTime.utc(today.year, today.month, today.day)
        .difference(DateTime.utc(timestamp.year, timestamp.month, timestamp.day))
        .inDays;

    return switch (days) {
      0 => l10n.todayAt(
          dates.formatTimeOfDay(
            TimeOfDay.fromDateTime(timestamp),
            alwaysUse24HourFormat: use24Hours,
          ),
        ),
      1 => l10n.yesterday,
      > 1 && < 7 => l10n.daysAgo(days),
      _ => dates.formatCompactDate(timestamp),
    };
  }
}
