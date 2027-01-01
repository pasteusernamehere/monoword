import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monoword/l10n/l10n.dart';

import '../helpers/epub_builder.dart';
import '../helpers/test_app.dart';

/// Overflowing content fails a widget test, so visiting each screen is enough.
void main() {
  const sizes = {
    'a small phone': Size(320, 520),
    'a phone on its side': Size(800, 360),
    'a tablet': Size(1024, 1366),
  };

  for (final (name, size, locale) in [
    for (final MapEntry(key: name, value: size) in sizes.entries)
      for (final locale in AppLocalizations.supportedLocales)
        (name, size, locale),
  ]) {
    testWidgets('every screen fits $name with large text in "$locale"',
        (tester) async {
      final l10n = lookupAppLocalizations(locale);
      final app = TestApp(tester, locale: locale);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      const title = 'A Very Long Title That Certainly Does Not Fit on One Line';
      await app.addBook(title: title, cover: pixelPng);
      await app.addBook(title: 'Second', chapter: 1);
      await app.launch();
      await app.tap(find.byTooltip(l10n.settings));
      for (final section in [l10n.pauseMultipliers, l10n.pauseParagraph]) {
        await tester.scrollUntilVisible(
          find.text(section),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text(section));
        await app.settle();
        if (section == l10n.pauseMultipliers) {
          await app.tap(find.text(section));
        }
      }
      for (final link in [l10n.aboutMonoWord, l10n.readPrivacyPolicy]) {
        await tester.scrollUntilVisible(
          find.text(link),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.ensureVisible(find.text(link));
        await app.settle();
        await app.tap(find.text(link));
      }
      expect(find.text(l10n.privacyPolicy), findsOneWidget);
      await app.tap(find.byTooltip(l10n.back));
      await app.tap(find.byTooltip(l10n.back));
      await app.tap(find.byTooltip(l10n.back));
      await tester.ensureVisible(find.text(title));
      await app.settle();
      await app.tap(find.text(title));
      await app.tap(find.text(l10n.startReading));
      await app.tap(find.byTooltip(l10n.tableOfContents));
      await app.tap(find.text(l10n.cancel));
      await app.tap(find.byTooltip(l10n.addBookmark));
      await app.tap(find.byTooltip(l10n.viewBookmarks));
      await app.tap(find.byTooltip(l10n.back));
      await app.tap(find.byTooltip(l10n.settings));
      await app.tap(find.byTooltip(l10n.back));
      expect(find.byTooltip(l10n.play), findsOneWidget);
    });
  }
}
