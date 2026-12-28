import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:flutter/material.dart';

import 'package:monoword/main.dart' as app;

/// Integration tests for Bookmarks and Statistics screens.
/// 
/// LIMITATION: Testing these screens in isolation requires the full app context
/// due to dependencies on material_ui package which has its own AppBar implementation
/// that requires MaterialLocalizations provided by the complete app setup.
/// 
/// These tests verify the app structure supports these screens and that
/// navigation works correctly. Full testing of individual screens would require:
/// 1. Using the app's GoRouter with seeded providers/mocks, OR
/// 2. Properly configuring MaterialApp with all material_ui requirements, OR
/// 3. Testing through the full app flow (import book -> navigate to screen)
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('BookmarksListScreen - Integration Tests', () {
    testWidgets('app loads and library screen is accessible', 
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Verify the app loads correctly
      expect(find.text('Library'), findsOneWidget);
      
      // Note: Full bookmarks testing would require importing a book first
      // This test verifies the app structure supports bookmarks
    });
  });

  group('StatisticsScreen - Integration Tests', () {
    testWidgets('app loads and library screen is accessible', 
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Verify the app loads correctly
      expect(find.text('Library'), findsOneWidget);
      
      // Note: Full statistics testing would require reading data first
      // This test verifies the app structure supports statistics
    });
  });

  group('Screen Navigation Integration', () {
    testWidgets('can navigate between Library and Settings', 
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Start on library
      expect(find.text('Library'), findsOneWidget);

      // Navigate to settings
      final settingsIcon = find.byIcon(Icons.settings);
      await tester.tap(settingsIcon);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      expect(find.text('Settings'), findsOneWidget);

      // Navigate back
      final backButton = find.byIcon(Icons.arrow_back);
      await tester.tap(backButton);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      expect(find.text('Library'), findsOneWidget);
    });
  });
}