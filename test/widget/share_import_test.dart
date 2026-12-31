import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:monoword/core/platform/shared_file_receiver.dart';

import '../helpers/test_app.dart';

class FakeReceiver implements SharedFileReceiver {
  final controller = StreamController<SharedFile>();

  @override
  Stream<SharedFile> get sharedFiles => controller.stream;
}

void main() {
  late FakeReceiver receiver;

  setUp(() => receiver = FakeReceiver());

  SharedFile moby({String name = 'moby.epub', String? mimeType}) => SharedFile(
        name: name,
        bytes: TestApp.fixture('moby_dick.epub'),
        mimeType: mimeType,
      );

  testWidgets('a share that launches the app can be imported', (tester) async {
    receiver.controller.add(moby());
    final app = TestApp(sharedFiles: receiver);
    await app.pump(tester);

    expect(find.text('Import Book?'), findsOneWidget);
    expect(find.text('You shared: moby.epub'), findsOneWidget);

    await tester.tap(find.text('Import'));
    await app.settle(tester);
    await app.settle(tester);

    expect(find.text('Import Book?'), findsNothing);
    expect(find.textContaining('Moby'), findsOneWidget);
    expect(await tester.runAsync(app.db.getAllBooks), hasLength(1));
  });

  testWidgets('cancelling imports nothing', (tester) async {
    final app = TestApp(sharedFiles: receiver);
    await app.pump(tester);
    receiver.controller.add(moby());
    await app.settle(tester);

    await tester.tap(find.text('Cancel'));
    await app.settle(tester);
    expect(find.text('Import Book?'), findsNothing);
    expect(await tester.runAsync(app.db.getAllBooks), isEmpty);
  });

  testWidgets('a broken file shows its error and can be dismissed',
      (tester) async {
    final app = TestApp(sharedFiles: receiver);
    await app.pump(tester);
    receiver.controller.add(
      SharedFile(name: 'broken.epub', bytes: Uint8List(4)),
    );
    await app.settle(tester);
    await tester.tap(find.text('Import'));
    await app.settle(tester);

    expect(find.textContaining('Import failed'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await app.settle(tester);
    expect(find.text('Import Book?'), findsNothing);
  });

  testWidgets('system back dismisses the dialog and the next share works',
      (tester) async {
    final app = TestApp(sharedFiles: receiver);
    await app.pump(tester);
    receiver.controller.add(moby());
    await app.settle(tester);
    await tester.binding.handlePopRoute();
    await app.settle(tester);
    expect(find.text('Import Book?'), findsNothing);

    receiver.controller.add(moby(name: 'second.epub'));
    await app.settle(tester);
    expect(find.text('You shared: second.epub'), findsOneWidget);
  });

  testWidgets('unusable shares explain themselves', (tester) async {
    final app = TestApp(sharedFiles: receiver);
    await app.pump(tester);

    receiver.controller.add(moby(name: 'notes.pdf'));
    await app.settle(tester);
    expect(find.text('Only EPUB files can be imported.'), findsOneWidget);

    receiver.controller.addError(const MultipleFilesSharedException(3));
    await app.settle(tester);
    await app.settle(tester);
    expect(find.textContaining('3 files were shared'), findsOneWidget);

    receiver.controller.addError(Exception('gone'));
    await app.settle(tester);
    await app.settle(tester);
    expect(find.text('The shared file could not be read.'), findsOneWidget);
    expect(find.text('Import Book?'), findsNothing);
  });

  testWidgets('an EPUB name with an image type is refused', (tester) async {
    final app = TestApp(sharedFiles: receiver);
    await app.pump(tester);
    receiver.controller.add(moby(mimeType: 'image/png'));
    await app.settle(tester);
    expect(find.text('Only EPUB files can be imported.'), findsOneWidget);
  });
}
