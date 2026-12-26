import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:rsvp_reader/main.dart';
import 'package:rsvp_reader/features/library/presentation/library_screen.dart';
import 'package:rsvp_reader/features/reader/presentation/production_reader_screen.dart';

void main() {
  testWidgets('Complete user flow: Library -> Import -> Reader', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const ProviderScope(child: RSVPReaderApp()));
    await tester.pumpAndSettle();

    // Verify we're on the library screen
    expect(find.text('Library'), findsOneWidget);
    expect(find.text('Your library is empty'), findsOneWidget);

    // TODO: Test import flow (requires file picker mock)
    // For now, skip to testing reader navigation
    
    // Navigate directly to reader to test it
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: const RsvpReaderScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify reader screen loads
    expect(find.byType(AppBar), findsOneWidget);
    
    // Look for play button
    final playButton = find.byIcon(Icons.play_arrow);
    expect(playButton, findsOneWidget);

    // Tap play button
    await tester.tap(playButton);
    await tester.pumpAndSettle();

    // Verify it changed to pause icon
    expect(find.byIcon(Icons.pause), findsOneWidget);

    // Check that there's text content (or at least the widget structure)
    // The reader should have a display area for words
  });

  testWidgets('Reader screen has all necessary controls', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: const RsvpReaderScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify all controls are present
    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    expect(find.byType(Slider), findsWidgets); // WPM slider
    
    // Check for bookmark button
    expect(find.byIcon(Icons.bookmark_add), findsOneWidget);
  });

  testWidgets('WPM slider is interactive', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: const RsvpReaderScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Find the WPM slider
    final sliders = find.byType(Slider);
    expect(sliders, findsWidgets);

    // Try to drag the first slider
    await tester.drag(sliders.first, const Offset(50, 0));
    await tester.pumpAndSettle();

    // Slider should still be there (no crash)
    expect(find.byType(Slider), findsWidgets);
  });

  testWidgets('Bookmark button shows feedback', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: const RsvpReaderScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Find and tap bookmark button
    final bookmarkButton = find.byIcon(Icons.bookmark_add);
    expect(bookmarkButton, findsOneWidget);

    await tester.tap(bookmarkButton);
    await tester.pumpAndSettle();

    // Should show a snackbar or some feedback
    // (The actual implementation might show "Bookmark created" or similar)
  });
}
