import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:icu_kit/icu_kit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monoword/core/platform/document_picker.dart';

import '../helpers/test_app.dart';

void main() {
  setUpAll(IcuKit.init);

  double? progress(WidgetTester tester) {
    final bar = find.byType(LinearProgressIndicator);
    if (bar.evaluate().isEmpty) return null;
    return tester.widget<LinearProgressIndicator>(bar).value;
  }

  testWidgets('an empty library explains how to start', (tester) async {
    await TestApp().pump(tester);
    expect(find.text('Your library is empty'), findsOneWidget);
    expect(find.text('Import an EPUB to get started'), findsOneWidget);
  });

  testWidgets('importing adds the picked book', (tester) async {
    final app = TestApp();
    app.picker.file = PickedFile(
      name: 'moby.epub',
      bytes: TestApp.fixture('moby_dick.epub'),
    );
    await app.pump(tester);
    await tester.tap(find.text('Import Book'));
    await app.settle(tester);
    await app.settle(tester);

    expect(find.textContaining('Moby'), findsOneWidget);
    expect(find.text('Your library is empty'), findsNothing);
  });

  testWidgets('a failed import says so; a cancelled one says nothing',
      (tester) async {
    final app = TestApp();
    await app.pump(tester);
    await tester.tap(find.text('Import Book'));
    await app.settle(tester);
    expect(find.byType(SnackBar), findsNothing);

    app.picker.file = PickedFile(name: 'x.epub', bytes: Uint8List(4));
    await tester.tap(find.text('Import Book'));
    await app.settle(tester);
    expect(find.textContaining('Import failed'), findsOneWidget);
  });

  testWidgets('progress appears after reading and matches the position',
      (tester) async {
    final app = TestApp();
    await app.addBook();
    await app.pump(tester);
    expect(progress(tester), isNull, reason: 'the book is unread');

    await app.openBook(tester);
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byTooltip('Next chapter'));
      await app.settle(tester);
    }
    await tester.tap(find.byTooltip('Back'));
    await app.settle(tester);

    // The start of chapter 5 of 10.
    expect(find.text('Library'), findsOneWidget);
    expect(progress(tester), closeTo(0.4, 0.001));
  });

  testWidgets('a removed book takes its file and data with it',
      (tester) async {
    final app = TestApp();
    final id = await app.addBook(chapter: 2);
    final key = (await app.db.getBook(id))!.storageKey;
    await app.pump(tester);

    Future<void> remove(String answer) async {
      await tester.longPress(find.text('Moby Dick'));
      await app.settle(tester);
      await tester.tap(find.text('Remove from Library'));
      await app.settle(tester);
      expect(find.textContaining('Are you sure'), findsOneWidget);
      await tester.tap(find.text(answer));
      await app.settle(tester);
    }

    await remove('Cancel');
    expect(find.text('Moby Dick'), findsOneWidget);

    await remove('Remove');
    expect(find.text('Moby Dick'), findsNothing);
    await tester.runAsync(() async {
      expect(await app.db.getBook(id), isNull);
      expect(await app.db.getProgress(id), isNull);
      expect(await app.storage.loadDocument(key), isNull);
    });
  });

  testWidgets('a database failure is shown', (tester) async {
    final app = TestApp();
    await app.db.customStatement('DROP TABLE books');
    await app.pump(tester);
    expect(find.text('Error loading library'), findsOneWidget);
  });
}
