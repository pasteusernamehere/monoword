import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monoword/core/platform/shared_file_receiver.dart';

import '../helpers/test_app.dart';

void main() {
  SharedFile book({String name = 'numbered.epub', String? mimeType}) =>
      SharedFile(name: name, bytes: TestApp.numberedBook, mimeType: mimeType);

  Future<void> share(TestApp app, SharedFile file) async {
    app.shares.controller.add(file);
    await app.settle();
  }

  testWidgets('a share that launches the app can be imported', (tester) async {
    final app = TestApp(tester);
    app.shares.controller.add(book());
    await app.launch();
    expect(find.text('Import Book?'), findsOneWidget);
    expect(find.text('You shared: numbered.epub'), findsOneWidget);

    await app.tap(find.text('Import'));
    expect(find.text('Import Book?'), findsNothing);
    expect(find.text('Numbered Book'), findsOneWidget);
  });

  testWidgets('cancelling imports nothing', (tester) async {
    final app = TestApp(tester);
    await app.launch();
    await share(app, book());
    await app.tap(find.text('Cancel'));
    expect(find.text('Import Book?'), findsNothing);
    expect(await app.run(app.db.getAllBooks), isEmpty);
  });

  testWidgets('a broken file shows its error and can be dismissed',
      (tester) async {
    final app = TestApp(tester);
    await app.launch();
    await share(app, SharedFile(name: 'broken.epub', bytes: Uint8List(4)));
    await app.tap(find.text('Import'));
    expect(find.textContaining('Import failed'), findsOneWidget);
    await app.tap(find.text('Cancel'));
    expect(find.text('Import Book?'), findsNothing);
  });

  testWidgets('a book that is in the library already is not added again',
      (tester) async {
    final app = TestApp(tester);
    await app.launch();
    await share(app, book());
    await app.tap(find.text('Import'));

    await share(app, book(name: 'copy.epub'));
    await app.tap(find.text('Import'));
    expect(
      find.text('"Numbered Book" is already in your library.'),
      findsOneWidget,
    );
    expect(find.text('Import'), findsNothing);

    await app.tap(find.text('Close'));
    expect(find.byType(AlertDialog), findsNothing);
    expect(await app.run(app.db.getAllBooks), hasLength(1));
  });

  testWidgets('system back dismisses the dialog and the next share works',
      (tester) async {
    final app = TestApp(tester);
    await app.launch();
    await share(app, book());
    await app.systemBack();
    expect(find.text('Import Book?'), findsNothing);

    await share(app, book(name: 'second.epub'));
    expect(find.text('You shared: second.epub'), findsOneWidget);
  });

  testWidgets('unusable shares explain themselves', (tester) async {
    final app = TestApp(tester);
    await app.launch();

    Future<void> expectMessage(String message) async {
      await app.pumpUntil(() => find.textContaining(message).evaluate().isNotEmpty);
      expect(find.textContaining(message), findsOneWidget);
      expect(find.text('Import Book?'), findsNothing);
    }

    app.shares.controller.add(book(name: 'notes.pdf'));
    await expectMessage('Only EPUB files can be imported.');
    app.shares.controller.addError(const MultipleFilesSharedException(3));
    await expectMessage('3 files were shared');
    app.shares.controller.addError(Exception('gone'));
    await expectMessage('The shared file could not be read.');
    app.shares.controller.add(book(mimeType: 'image/png'));
    await expectMessage('Only EPUB files can be imported.');
    await app.settle();
  });
}
