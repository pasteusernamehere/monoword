import 'package:flutter_test/flutter_test.dart';
import 'package:monoword/core/utilities/date_formatter.dart';

void main() {
  final now = DateTime(2026, 3, 10, 0, 30);

  String format(DateTime time) => DateFormatter.formatTimestamp(time, now: now);

  test('counts calendar days, not 24-hour periods', () {
    expect(format(DateTime(2026, 3, 10, 0, 5)), 'Today at 00:05');
    expect(format(DateTime(2026, 3, 9, 23, 50)), 'Yesterday');
    expect(format(DateTime(2026, 3, 8, 23, 50)), '2 days ago');
    expect(format(DateTime(2026, 3, 4)), '6 days ago');
  });

  test('older and future times show the date', () {
    expect(format(DateTime(2026, 3, 3)), '03/03/2026');
    expect(format(DateTime(2026, 3, 11)), '11/03/2026');
  });
}
