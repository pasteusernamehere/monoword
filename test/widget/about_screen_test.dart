import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:monoword/features/settings/presentation/about_screen.dart';

void main() {
  group('AboutScreen', () {
    testWidgets('renders app name and version', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: AboutScreen()));

      expect(find.text('MonoWord'), findsOneWidget);
      expect(find.text('Version 1.0.0'), findsOneWidget);
    });

    testWidgets('displays app description', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: AboutScreen()));

      expect(
        find.textContaining('RSVP'),
        findsOneWidget,
      );
    });

    testWidgets('shows copyright notice', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: AboutScreen()));

      expect(find.textContaining('© 2026 Scott Morton'), findsOneWidget);
      expect(find.textContaining('Independent Developer'), findsOneWidget);
    });

    testWidgets('displays license information card', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: AboutScreen()));

      // Scroll to make the license card visible
      final licenseTitleFinder = find.text('License');
      await tester.scrollUntilVisible(licenseTitleFinder, 200.0);
      await tester.pumpAndSettle();

      expect(find.text('License'), findsOneWidget);
      expect(find.textContaining('MonoWord is licensed under the MIT License'), findsOneWidget);
      expect(find.text('View MIT License'), findsOneWidget);
    });

    testWidgets('has license button', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: AboutScreen()));

      // Scroll to make the button visible
      final buttonFinder = find.text('View Open Source Licenses');
      await tester.scrollUntilVisible(buttonFinder, 200.0);
      await tester.pumpAndSettle();

      expect(buttonFinder, findsOneWidget);
    });

    testWidgets('license button opens license page', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: AboutScreen()));
      
      // Scroll to make the button visible
      final buttonFinder = find.text('View Open Source Licenses');
      await tester.scrollUntilVisible(buttonFinder, 200.0);
      await tester.pumpAndSettle();

      // Tap the license button
      await tester.tap(buttonFinder);
      await tester.pumpAndSettle();

      // Verify we're on the license page
      expect(find.text('Licenses'), findsOneWidget);
    });

    testWidgets('has back navigation', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: AboutScreen(),
        ),
      );

      // Check that back button exists
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    });
  });
}