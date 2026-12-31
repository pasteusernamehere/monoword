import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/epub_builder.dart';
import '../helpers/test_app.dart';

/// Overflowing content fails a widget test, so visiting each screen is enough.
void main() {
  const sizes = {
    'a small phone': Size(320, 520),
    'a phone on its side': Size(800, 360),
    'a tablet': Size(1024, 1366),
  };

  for (final MapEntry(key: name, value: size) in sizes.entries) {
    testWidgets('every screen fits $name with large text', (tester) async {
      final app = TestApp(tester);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      const title = 'A Very Long Title That Certainly Does Not Fit on One Line';
      await app.addBook(title: title, cover: pixelPng);
      await app.addBook(title: 'Second', chapter: 1);
      await app.launch();
      await app.tap(find.byTooltip('Settings'));
      for (final link in ['About MonoWord', 'Read Privacy Policy']) {
        await tester.scrollUntilVisible(
          find.text(link),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.ensureVisible(find.text(link));
        await app.settle();
        await app.tap(find.text(link));
      }
      expect(find.textContaining('collects no data'), findsOneWidget);
      await app.tap(find.byTooltip('Back'));
      await app.tap(find.byTooltip('Back'));
      await app.tap(find.byTooltip('Back'));
      await tester.ensureVisible(find.text(title));
      await app.settle();
      await app.tap(find.text(title));
      await app.tap(find.text('Start Reading'));
      await app.tap(find.byTooltip('Table of Contents'));
      await app.tap(find.text('Cancel'));
      await app.tap(find.byTooltip('Add Bookmark'));
      await app.tap(find.byTooltip('View Bookmarks'));
      await app.tap(find.byTooltip('Back'));
      await app.tap(find.byTooltip('Settings'));
      await app.tap(find.byTooltip('Back'));
      expect(find.byTooltip('Play'), findsOneWidget);
    });
  }
}
