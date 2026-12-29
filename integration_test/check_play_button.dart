import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:drift/drift.dart' show Value;

import 'package:monoword/core/storage/database.dart';
import 'package:monoword/core/storage/database_provider.dart';
import 'package:monoword/app/router.dart';
import 'package:monoword/core/platform/providers.dart';
import '../test/mocks/in_memory_document_storage.dart';

void main() {
  testWidgets('Check play button behavior', (WidgetTester tester) async {
    final db = AppDatabase.forTesting();
    final router = createRouter();
    final storage = InMemoryDocumentStorage();
    
    final assetData = await rootBundle.load(
      'test/fixtures/epubs/original_test_book.epub',
    );
    final epubBytes = assetData.buffer.asUint8List();
    await storage.saveDocument(epubBytes, 'test_book.epub');
    
    await db.into(db.books).insert(BooksCompanion.insert(
      title: 'Test Book',
      author: Value('Test Author'),
      storageKey: 'test_book.epub',
    ));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          documentStorageProvider.overrideWithValue(storage),
        ],
        child: MaterialApp.router(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('en', 'US')],
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    router.go('/reader/1');
    await tester.pumpAndSettle();
    await tester.pumpAndSettle(const Duration(seconds: 3));

    debugPrint('\n=== BEFORE TAP ===');
    debugPrint('Play icons: ${find.byIcon(Icons.play_arrow).evaluate().length}');
    debugPrint('Pause icons: ${find.byIcon(Icons.pause).evaluate().length}');
    
    final playButton = find.byIcon(Icons.play_arrow);
    if (playButton.evaluate().isNotEmpty) {
      await tester.tap(playButton.first);
      debugPrint('Tapped play button');
    }
    
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    debugPrint('\n=== AFTER TAP ===');
    debugPrint('Play icons: ${find.byIcon(Icons.play_arrow).evaluate().length}');
    debugPrint('Pause icons: ${find.byIcon(Icons.pause).evaluate().length}');
    debugPrint('Scaffold count: ${find.byType(Scaffold).evaluate().length}');
    debugPrint('FloatingActionButton count: ${find.byType(FloatingActionButton).evaluate().length}');
    
    // Check what text is visible
    final texts = find.byType(Text);
    debugPrint('\nVisible text after tap:');
    for (var i = 0; i < texts.evaluate().length && i < 10; i++) {
      final element = texts.at(i).evaluate().first;
      final textWidget = element.widget as Text;
      debugPrint('  ${i}: "${textWidget.data}"');
    }
    
    await db.closeDatabase();
  });
}
