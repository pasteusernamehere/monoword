import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monoword/core/platform/document_picker.dart';
import 'package:monoword/core/platform/providers.dart';
import 'package:monoword/core/storage/database_provider.dart';
import 'package:monoword/features/library/application/library_controller.dart';
import 'package:monoword/features/reader/application/epub_reader_controller.dart';
import 'package:monoword/main.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../test/helpers/epub_builder.dart';
import '../test/helpers/fakes.dart';

/// Runs the app on the device's own database, files and plugins. Only the file
/// picker is replaced, since it belongs to the system.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a book and the position in it survive a restart',
      (tester) async {
    // The test looks for text, whatever the language of the device.
    tester.platformDispatcher.localesTestValue = [const Locale('en', 'US')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    final title = 'Device Test ${DateTime.now().millisecondsSinceEpoch}';
    final picker = FakeDocumentPicker()
      ..file = PickedFile(
        name: 'device.epub',
        bytes: buildEpub(
          title: title,
          language: 'zh',
          chapters: {'一': '<p>我今天很高兴。${'世界很大。' * 20}</p>'},
        ),
      );

    Future<ProviderContainer> launch() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [documentPickerProvider.overrideWithValue(picker)],
          child: const MonoWordApp(),
        ),
      );
      await tester.pumpAndSettle();
      return ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp)),
      );
    }

    Future<void> tap(Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
    }

    var app = await launch();
    await tap(find.text('Import Book'));
    await tester.scrollUntilVisible(find.text(title), 200);
    await tap(find.text(title));

    // Chinese is only split into words if the native library works.
    expect(
      app.read(epubReaderControllerProvider).tokenizedWords.length,
      greaterThan(20),
    );
    await tester.tap(find.byTooltip('Play'));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(await WakelockPlus.enabled, isTrue);
    await tap(find.byType(Scaffold).last);
    expect(await WakelockPlus.enabled, isFalse);
    final word = app.read(epubReaderControllerProvider).currentWordIndex;
    expect(word, greaterThan(2));

    app = await launch();
    await tester.scrollUntilVisible(find.text(title), 200);
    await tap(find.text(title));
    expect(app.read(epubReaderControllerProvider).currentWordIndex, word);

    // Leave the device as it was, and prove that the file goes too.
    final books = await app.read(databaseProvider).getAllBooks();
    final book = books.singleWhere((book) => book.title == title);
    await app.read(libraryControllerProvider.notifier).removeBook('${book.id}');
    expect(
      await app.read(documentStorageProvider).loadDocument(book.storageKey),
      isNull,
    );
  });
}
