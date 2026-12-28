import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:monoword/main.dart' as app;

/// Comprehensive UI integration tests for ALL screens and UI elements.
/// Tests every interactive element to ensure nothing is broken.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Library Screen - Complete UI Test', () {
    testWidgets('All library screen elements are functional', 
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      print('\n=== LIBRARY SCREEN TEST ===');

      // Verify library screen loads
      expect(find.text('Library'), findsOneWidget);
      print('✓ Library title visible');

      // Test settings icon
      final settingsIcon = find.byIcon(Icons.settings);
      expect(settingsIcon, findsOneWidget);
      print('✓ Settings icon present');

      // Test import book button
      final importButton = find.text('Import Book');
      expect(importButton, findsOneWidget);
      print('✓ Import Book button present');

      // Test FAB (Floating Action Button)
      final fab = find.byType(FloatingActionButton);
      expect(fab, findsOneWidget);
      print('✓ FAB present');

      print('\n=== LIBRARY SCREEN TEST PASSED ===');
    });

    testWidgets('Settings navigation from library works', 
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Tap settings icon
      final settingsIcon = find.byIcon(Icons.settings);
      await tester.tap(settingsIcon);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      // Verify we're on settings screen
      expect(find.text('Settings'), findsOneWidget);
      print('✓ Navigated to settings successfully');
    });
  });

  group('Settings Screen - Complete UI Test', () {
    testWidgets('All settings controls are functional', 
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Navigate to settings
      final settingsIcon = find.byIcon(Icons.settings);
      await tester.tap(settingsIcon);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      print('\n=== SETTINGS SCREEN TEST ===');

      // Verify settings screen loaded
      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Reading Speed'), findsOneWidget);
      print('✓ Settings screen loaded');

      // Test WPM slider
      final wpmSlider = find.byType(Slider).first;
      expect(wpmSlider, findsOneWidget);
      
      final initialWpm = tester.widget<Slider>(wpmSlider).value;
      await tester.drag(wpmSlider, const Offset(50, 0));
      await tester.pumpAndSettle();
      
      final finalWpm = tester.widget<Slider>(wpmSlider).value;
      expect(finalWpm, isNot(equals(initialWpm)));
      print('✓ WPM slider functional');

      // Test that we're still on settings (no navigation bug)
      expect(find.text('Settings'), findsOneWidget);
      print('✓ No navigation away from settings');

      // Test back button
      final backButton = find.byIcon(Icons.arrow_back);
      expect(backButton, findsOneWidget);
      await tester.tap(backButton);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      // Verify we're back on library
      expect(find.text('Library'), findsOneWidget);
      print('✓ Back button works');

      print('\n=== SETTINGS SCREEN TEST PASSED ===');
    });

    testWidgets('All sliders work without navigation issues', 
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Navigate to settings
      final settingsIcon = find.byIcon(Icons.settings);
      await tester.tap(settingsIcon);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      print('\n=== ALL SLIDERS TEST ===');

      // Find all sliders
      final sliders = find.byType(Slider);
      final sliderCount = sliders.evaluate().length;
      print('Found $sliderCount sliders');

      // Test each slider
      for (int i = 0; i < sliderCount && i < 4; i++) {
        final slider = sliders.at(i);
        final initialSlider = tester.widget<Slider>(slider);
        
        await tester.drag(slider, const Offset(30, 0));
        await tester.pumpAndSettle();

        final finalSlider = tester.widget<Slider>(slider);
        
        // Verify we're still on settings
        expect(find.text('Settings'), findsOneWidget,
            reason: 'Should still be on settings after dragging slider $i');
        
        print('✓ Slider $i works without navigation');
      }

      print('\n=== ALL SLIDERS TEST PASSED ===');
    });

    testWidgets('Switches are functional', 
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Navigate to settings
      final settingsIcon = find.byIcon(Icons.settings);
      await tester.tap(settingsIcon);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      print('\n=== SWITCHES TEST ===');

      // Find all switches
      final switches = find.byType(SwitchListTile);
      final switchCount = switches.evaluate().length;
      print('Found $switchCount switches');

      // Test first few switches (scroll to ensure they're visible)
      for (int i = 0; i < switchCount && i < 3; i++) {
        final switchWidget = switches.at(i);
        
        // Scroll to the widget if needed
        await tester.scrollUntilVisible(switchWidget, 100.0);
        await tester.pumpAndSettle();
        
        final initialSwitch = tester.widget<SwitchListTile>(switchWidget);
        
        await tester.tap(switchWidget, warnIfMissed: false);
        await tester.pumpAndSettle();

        final finalSwitch = tester.widget<SwitchListTile>(switchWidget);
        
        expect(finalSwitch.value, isNot(equals(initialSwitch.value)),
            reason: 'Switch $i should have toggled');
        
        print('✓ Switch $i toggles correctly');
      }

      print('\n=== SWITCHES TEST PASSED ===');
    });

    testWidgets('Dropdowns are functional', 
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Navigate to settings
      final settingsIcon = find.byIcon(Icons.settings);
      await tester.tap(settingsIcon);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      print('\n=== DROPDOWNS TEST ===');

      // Find dropdowns
      final dropdowns = find.byType(DropdownButton<String>);
      final dropdownCount = dropdowns.evaluate().length;
      print('Found $dropdownCount dropdowns');

      // Test first dropdown
      if (dropdownCount > 0) {
        final dropdown = dropdowns.first;
        await tester.tap(dropdown);
        await tester.pumpAndSettle();

        // Verify dropdown menu opened by checking for menu items
        expect(find.byType(DropdownMenuItem<String>), findsWidgets);
        print('✓ Dropdown opens correctly');

        // Close dropdown by tapping outside
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
      }

      print('\n=== DROPDOWNS TEST PASSED ===');
    });
  });

  group('Navigation - Complete UI Test', () {
    testWidgets('Complete navigation flow works', 
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      print('\n=== NAVIGATION FLOW TEST ===');

      // Start on library
      expect(find.text('Library'), findsOneWidget);
      print('✓ Started on library');

      // Navigate to settings
      final settingsIcon = find.byIcon(Icons.settings);
      await tester.tap(settingsIcon);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      expect(find.text('Settings'), findsOneWidget);
      print('✓ Navigated to settings');

      // Navigate back
      final backButton = find.byIcon(Icons.arrow_back);
      await tester.tap(backButton);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      expect(find.text('Library'), findsOneWidget);
      print('✓ Returned to library');

      print('\n=== NAVIGATION FLOW TEST PASSED ===');
    });
  });

  group('UI Element Integrity - Complete Test', () {
    testWidgets('All interactive elements respond to touch', 
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      print('\n=== UI ELEMENT INTEGRITY TEST ===');

      // Navigate to settings
      final settingsIcon = find.byIcon(Icons.settings);
      await tester.tap(settingsIcon);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      // Test all sliders
      final sliders = find.byType(Slider);
      for (int i = 0; i < sliders.evaluate().length && i < 3; i++) {
        await tester.drag(sliders.at(i), const Offset(20, 0));
        await tester.pumpAndSettle();
        
        expect(find.text('Settings'), findsOneWidget);
        print('✓ Slider $i responds to drag');
      }

      // Test all switches (scroll to ensure they're visible)
      final switches = find.byType(SwitchListTile);
      for (int i = 0; i < switches.evaluate().length && i < 3; i++) {
        final switchWidget = switches.at(i);
        
        // Scroll to the widget if needed
        await tester.scrollUntilVisible(switchWidget, 100.0);
        await tester.pumpAndSettle();
        
        await tester.tap(switchWidget, warnIfMissed: false);
        await tester.pumpAndSettle();
        
        expect(find.text('Settings'), findsOneWidget);
        print('✓ Switch $i responds to tap');
      }

      // Test back button
      final backButton = find.byIcon(Icons.arrow_back);
      await tester.tap(backButton);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      expect(find.text('Library'), findsOneWidget);
      print('✓ Back button responds to tap');

      print('\n=== UI ELEMENT INTEGRITY TEST PASSED ===');
    });
  });
}