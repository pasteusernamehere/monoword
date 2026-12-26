import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:rsvp_reader/features/library/presentation/library_screen.dart';

void main() {
  group('LibraryScreen', () {
    testWidgets('displays empty state when no books', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [
              Locale('en', 'US'),
            ],
            home: LibraryScreen(),
          ),
        ),
      );

      // Pump a few frames to let the app initialize
      await tester.pump();
      await tester.pump(Duration(milliseconds: 100));

      expect(find.text('Your library is empty'), findsOneWidget);
      expect(find.text('Import an EPUB to get started'), findsOneWidget);
    });

    testWidgets('displays import button', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [
              Locale('en', 'US'),
            ],
            home: LibraryScreen(),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(Duration(milliseconds: 100));

      expect(find.byIcon(Icons.add), findsOneWidget);
      expect(find.text('Import Book'), findsOneWidget);
    });

    testWidgets('has app bar with settings button', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [
              Locale('en', 'US'),
            ],
            home: LibraryScreen(),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(Duration(milliseconds: 100));

      expect(find.text('Library'), findsOneWidget);
      expect(find.byIcon(Icons.settings), findsOneWidget);
    });
  });
}
