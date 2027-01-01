import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monoword/core/utilities/date_formatter.dart';
import 'package:monoword/l10n/l10n.dart';

void main() {
  final now = DateTime(2026, 3, 10, 14, 30);

  Future<String> format(
    DateTime time, {
    Locale locale = const Locale('en', 'US'),
    bool use24Hours = false,
  }) async =>
      DateFormatter.formatTimestamp(
        time,
        l10n: lookupAppLocalizations(locale),
        dates: await GlobalMaterialLocalizations.delegate.load(locale),
        use24Hours: use24Hours,
        now: now,
      );

  test('counts calendar days, not 24-hour periods', () async {
    expect(await format(DateTime(2026, 3, 10, 0, 5)), startsWith('Today at'));
    expect(await format(DateTime(2026, 3, 9, 23, 50)), 'Yesterday');
    expect(await format(DateTime(2026, 3, 8, 23, 50)), '2 days ago');
    expect(await format(DateTime(2026, 3, 4)), '6 days ago');
  });

  test('older and future times show the date as the country writes it',
      () async {
    const british = Locale('en', 'GB');
    expect(await format(DateTime(2026, 2, 27)), '2/27/2026');
    expect(await format(DateTime(2026, 2, 27), locale: british), '27/02/2026');
    expect(await format(DateTime(2026, 3, 11), locale: british), '11/03/2026');
  });

  test('the clock follows the device', () async {
    final time = DateTime(2026, 3, 10, 13, 5);
    expect(await format(time), matches(r'^Today at 1:05\sPM$'));
    expect(await format(time, use24Hours: true), 'Today at 13:05');
  });
}
