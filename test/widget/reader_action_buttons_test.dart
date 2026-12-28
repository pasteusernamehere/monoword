import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:rsvp_reader/core/storage/database.dart';
import 'package:rsvp_reader/core/storage/database_provider.dart';
import 'package:rsvp_reader/features/reader/presentation/production_reader_screen.dart';

/// Widget tests for reader screen structure.
///
/// Verifies that the reader screen loads and contains the expected UI structure.
void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase.forTesting();
  });

  tearDown(() async {
    await db.closeDatabase();
  });

  group('Reader Screen - Structure Tests', () {
    testWidgets('reader screen loads successfully', (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: const [Locale('en', 'US')],
            home: const RsvpReaderScreen(bookId: '1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify the screen loaded (Scaffold should exist).
      expect(find.byType(Scaffold), findsOneWidget);
    });

    testWidgets('reader screen has Stack layout for overlays', 
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: const [Locale('en', 'US')],
            home: const RsvpReaderScreen(bookId: '1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Stack exists (used for overlay layout).
      expect(find.byType(Stack), findsWidgets);
    });

    testWidgets('reader screen has GestureDetector for tap-to-pause', 
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: const [Locale('en', 'US')],
            home: const RsvpReaderScreen(bookId: '1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify GestureDetector exists (for tap-to-pause functionality).
      expect(find.byType(GestureDetector), findsWidgets);
    });
  });
}