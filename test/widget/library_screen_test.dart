import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:rsvp_reader/core/storage/database_provider.dart';
import 'package:rsvp_reader/core/storage/database.dart';
import 'package:rsvp_reader/features/library/presentation/library_screen.dart';

void main() {
  // Helper to wrap widget with material_ui MaterialApp and localizations
  Widget wrapWithMaterialApp(Widget child) {
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(AppDatabase.forTesting()),
      ],
      child: MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('en', 'US')],
        home: child,
      ),
    );
  }

  group('LibraryScreen', () {
    testWidgets('displays empty state when no books', (tester) async {
      await tester.pumpWidget(wrapWithMaterialApp(const LibraryScreen()));

      // Pump a few frames to let the app initialize
      await tester.pump();
      await tester.pump(Duration(milliseconds: 100));

      expect(find.text('Your library is empty'), findsOneWidget);
      expect(find.text('Import an EPUB to get started'), findsOneWidget);
    });

    testWidgets('displays import button', (tester) async {
      await tester.pumpWidget(wrapWithMaterialApp(const LibraryScreen()));

      await tester.pump();
      await tester.pump(Duration(milliseconds: 100));

      expect(find.byIcon(Icons.add), findsOneWidget);
      expect(find.text('Import Book'), findsOneWidget);
    });

    testWidgets('has app bar with settings button', (tester) async {
      await tester.pumpWidget(wrapWithMaterialApp(const LibraryScreen()));

      await tester.pump();
      await tester.pump(Duration(milliseconds: 100));

      expect(find.text('Library'), findsOneWidget);
      expect(find.byIcon(Icons.settings), findsOneWidget);
    });
  });
}
