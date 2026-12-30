/// Utility for formatting dates and timestamps in a human-readable format.
class DateFormatter {
  /// Format a timestamp as a human-readable string.
  /// 
  /// Returns:
  /// - "Today at HH:MM" for timestamps from today
  /// - "Yesterday" for timestamps from yesterday
  /// - "N days ago" for timestamps within the last week
  /// - "DD/MM/YYYY" for older timestamps
  static String formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays == 0) {
      return 'Today at ${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
    }
  }
}
