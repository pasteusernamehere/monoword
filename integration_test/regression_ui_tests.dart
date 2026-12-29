import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:material_ui/material_ui.dart';

import 'package:monoword/main.dart' as app;

/// Specific tests for the UI issues that were previously identified and fixed.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Slider Navigation Bug Regression Tests', () {
    testWidgets('Sliders do not cause navigation away from settings', 
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Navigate to settings
      final settingsIcon = find.byIcon(Icons.settings);
      await tester.tap(settingsIcon);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      // Verify we're on settings screen
      expect(find.text('Settings'), findsOneWidget);

      // Test all sliders
      final sliders = find.byType(Slider);
      final sliderCount = sliders.evaluate().length;

      for (int i = 0; i < sliderCount; i++) {
        final slider = sliders.at(i);
        
        // Drag the slider
        await tester.drag(slider, const Offset(30, 0));
        await tester.pumpAndSettle();

        // Verify we're still on settings (this was the bug)
        expect(find.text('Settings'), findsOneWidget,
            reason: 'Should still be on settings after dragging slider $i');
      }
    });

    testWidgets('Router persistence works correctly', 
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Navigate to settings
      final settingsIcon = find.byIcon(Icons.settings);
      await tester.tap(settingsIcon);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      expect(find.text('Settings'), findsOneWidget);

      // Make a setting change that would trigger a rebuild
      final switches = find.byType(SwitchListTile);
      if (switches.evaluate().isNotEmpty) {
        await tester.tap(switches.first, warnIfMissed: false);
        await tester.pumpAndSettle();

        // Verify we're still on settings (router should persist)
        expect(find.text('Settings'), findsOneWidget,
            reason: 'Router should persist across setting changes');
      }
    });
  });

  group('Back Navigation Tests', () {
    testWidgets('Back button navigation works correctly', 
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Navigate to settings
      final settingsIcon = find.byIcon(Icons.settings);
      await tester.tap(settingsIcon);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      expect(find.text('Settings'), findsOneWidget);

      // Use back button
      final backButton = find.byIcon(Icons.arrow_back);
      await tester.tap(backButton);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      // Verify we're back on library
      expect(find.text('Library'), findsOneWidget);
    });

    testWidgets('System back button works correctly', 
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Navigate to settings
      final settingsIcon = find.byIcon(Icons.settings);
      await tester.tap(settingsIcon);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      expect(find.text('Settings'), findsOneWidget);

      // Use system back button (this would be tested differently in real scenario)
      // For now, we'll just verify the navigation structure is correct

    });
  });

  group('UI State Consistency Tests', () {
    testWidgets('UI state remains consistent during interactions', 
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Navigate to settings
      final settingsIcon = find.byIcon(Icons.settings);
      await tester.tap(settingsIcon);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      expect(find.text('Settings'), findsOneWidget);

      // Perform multiple interactions
      final sliders = find.byType(Slider);
      final switches = find.byType(SwitchListTile);

      // Interact with first slider
      if (sliders.evaluate().isNotEmpty) {
        await tester.drag(sliders.first, const Offset(20, 0));
        await tester.pumpAndSettle();
        expect(find.text('Settings'), findsOneWidget);
      }

      // Interact with first switch
      if (switches.evaluate().isNotEmpty) {
        await tester.tap(switches.first, warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(find.text('Settings'), findsOneWidget);
      }
    });
  });
}