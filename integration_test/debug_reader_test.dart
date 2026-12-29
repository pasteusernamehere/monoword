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
  late AppDatabase db;
  late GoRouter router;
  late InMemoryDocumentStorage storage;

  setUp(() async {
    db = AppDatabase.forTesting();
    router = createRouter();
    storage = InMemoryDocumentStorage();
    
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
  });

  tearDown(() async {
    await db.closeDatabase();
  });

  testWidgets('Debug reader screen rendering', (WidgetTester tester) async {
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

    // Navigate to reader
    router.go('/reader/1');
    await tester.pumpAndSettle();
    await tester.pumpAndSettle(const Duration(seconds: 3));

    // Debug: print what widgets are actually present
    debugPrint('\n=== WIDGET TREE ANALYSIS ===');
    debugPrint('Total widgets: ${find.byType(StatelessWidget).evaluate().length + find.byType(StatefulWidget).evaluate().length}');
    debugPrint('Scaffold count: ${find.byType(Scaffold).evaluate().length}');
    debugPrint('AppBar count: ${find.byType(AppBar).evaluate().length}');
    debugPrint('FloatingActionButton count: ${find.byType(FloatingActionButton).evaluate().length}');
    
    // Check for any icons
    final playIcon = find.byIcon(Icons.play_arrow);
    debugPrint('Play icon count: ${playIcon.evaluate().length}');
    
    // Try to find the book title
    final bookTitle = find.text('Test Book');
    debugPrint('Book title found: ${bookTitle.evaluate().length > 0}');
    
    // Print all text widgets
    final texts = find.byType(Text);
    debugPrint('\nAll text widgets (${texts.evaluate().length}):');
    for (var i = 0; i < texts.evaluate().length && i < 20; i++) {
      final element = texts.at(i).evaluate().first;
      final textWidget = element.widget as Text;
      debugPrint('  ${i}: "${textWidget.data}"');
    }
  });
}
