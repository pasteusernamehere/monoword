import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monoword/core/platform/document_picker.dart';

import '../helpers/epub_builder.dart';
import '../helpers/test_app.dart';

void main() {
  double? progress(WidgetTester tester) {
    final bar = find.byType(LinearProgressIndicator);
    if (bar.evaluate().isEmpty) return null;
    return tester.widget<LinearProgressIndicator>(bar).value;
  }

  testWidgets('an empty library explains how to start', (tester) async {
    await TestApp(tester).launch();
    expect(find.text('Library'), findsOneWidget);
    expect(find.text('Your library is empty'), findsOneWidget);
    expect(find.text('Import an EPUB to get started'), findsOneWidget);
  });

  testWidgets('an imported book appears with its cover and survives a restart',
      (tester) async {
    final app = TestApp(tester);
    app.picker.file = PickedFile(
      name: 'covered.epub',
      bytes: buildEpub(
        title: 'Covered Book',
        author: 'Jane Doe',
        cover: pixelPng,
        chapters: {'One': '<p>word</p>'},
      ),
    );
    await app.launch();
    await app.tap(find.text('Import Book'));

    expect(find.text('Covered Book'), findsOneWidget);
    expect(find.text('Jane Doe'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(Card), matching: find.byType(Image)),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.menu_book), findsNothing);

    await app.launch();
    expect(find.text('Covered Book'), findsOneWidget);
  });

  testWidgets('a book without title and author has stand-ins',
      (tester) async {
    final app = TestApp(tester);
    app.picker.file = PickedFile(
      name: 'nameless.epub',
      bytes: buildEpub(title: ' ', author: '', chapters: {'One': '<p>word</p>'}),
    );
    await app.launch();
    await app.tap(find.text('Import Book'));
    expect(find.text('Unknown Author'), findsOneWidget);
    // Only the screen says so: the text depends on the language.
    final book = (await app.run(app.db.getAllBooks)).single;
    expect((book.title, book.author), ('', null));

    await app.openBook('Unknown Title');
    expect(find.text('One'), findsOneWidget);
    expect(find.text('Unknown Title'), findsWidgets);
  });

  testWidgets('a book without a cover shows a placeholder', (tester) async {
    final app = TestApp(tester);
    await app.addBook();
    await app.launch();
    expect(find.byIcon(Icons.menu_book), findsOneWidget);
  });

  testWidgets('a failed import says so; a cancelled one says nothing',
      (tester) async {
    final app = TestApp(tester);
    await app.launch();
    await app.tap(find.text('Import Book'));
    expect(find.byType(SnackBar), findsNothing);

    app.picker.file = PickedFile(name: 'x.epub', bytes: Uint8List(4));
    await tester.tap(find.text('Import Book'));
    await app.pumpUntil(() => find.byType(SnackBar).evaluate().isNotEmpty);
    expect(find.textContaining('Import failed'), findsOneWidget);
    expect(find.text('Your library is empty'), findsOneWidget);
    await app.settle();
  });

  testWidgets('importing the same file again says that it is there',
      (tester) async {
    final app = TestApp(tester);
    app.picker.file =
        PickedFile(name: 'numbered.epub', bytes: TestApp.numberedBook);
    await app.launch();
    await app.tap(find.text('Import Book'));

    await tester.tap(find.text('Import Book'));
    await app.pumpUntil(() => find.byType(SnackBar).evaluate().isNotEmpty);
    expect(
      find.text('"Numbered Book" is already in your library.'),
      findsOneWidget,
    );
    expect(find.byType(Card), findsOneWidget);
    await app.settle();
  });

  testWidgets('progress appears after reading and matches the position',
      (tester) async {
    final app = TestApp(tester);
    await app.addBook();
    await app.launch();
    expect(progress(tester), isNull, reason: 'the book is unread');

    await app.openBook('Numbered Book');
    for (var i = 0; i < 4; i++) {
      await app.tap(find.byTooltip('Next chapter'));
    }
    await app.tap(find.byTooltip('Back'));

    // The start of chapter 5 of 10.
    expect(find.text('Library'), findsOneWidget);
    expect(progress(tester), closeTo(0.4, 0.001));
  });

  testWidgets('removing a book asks first, then deletes everything about it',
      (tester) async {
    final app = TestApp(tester);
    final id = await app.addBook(chapter: 2, cover: pixelPng);
    await app.addBook(title: 'Kept Book');
    await app.launch();

    Future<void> remove(String answer) async {
      await app.showBook('Numbered Book');
      await tester.longPress(find.text('Numbered Book'));
      await app.settle();
      await app.tap(find.text('Remove from Library'));
      expect(find.textContaining('remove "Numbered Book"'), findsOneWidget);
      await app.tap(find.text(answer));
    }

    await remove('Cancel');
    await app.launch();
    expect(find.text('Numbered Book'), findsOneWidget);

    await remove('Remove');
    expect(find.text('Numbered Book'), findsNothing);
    expect(find.text('Kept Book'), findsOneWidget);
    expect(await app.run(() => app.db.getBook(id)), isNull);
    expect(await app.run(() => app.db.getProgress(id)), isNull);
    expect(app.storage.files.keys, ['Kept Book.epub']);
  });

  testWidgets('a database failure is shown', (tester) async {
    final app = TestApp(tester);
    await app.run(() => app.db.customStatement('DROP TABLE books'));
    await app.launch();
    expect(find.text('Error loading library'), findsOneWidget);
    expect(find.textContaining('could not be read'), findsOneWidget);
    expect(find.textContaining('SqliteException'), findsNothing);
  });
}
