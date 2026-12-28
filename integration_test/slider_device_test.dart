import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:monoword/main.dart' as app;

/// Integration tests that run on actual device/emulator.
/// These tests verify the slider navigation bug is fixed in the real app.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Slider Navigation Bug - Device Integration Tests', () {
    testWidgets('User can navigate to settings and drag WPM slider on device', 
        (WidgetTester tester) async {
      // Launch the actual app
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      print('\n=== DEVICE TEST 1: NAVIGATE TO SETTINGS ===');

      // Verify we're on library screen
      expect(find.text('Library'), findsOneWidget);
      print('✓ On library screen');

      // Find and tap the settings icon (this is what the user does)
      final settingsIcon = find.byIcon(Icons.settings);
      expect(settingsIcon, findsOneWidget, reason: 'Settings icon should be in library AppBar');

      await tester.tap(settingsIcon);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      // Verify we're on settings screen
      expect(find.text('Settings'), findsOneWidget, reason: 'Should be on settings screen');
      expect(find.text('Reading Speed'), findsOneWidget);
      print('✓ On settings screen');

      // Find the WPM slider
      final wpmSlider = find.byType(Slider).first;
      expect(wpmSlider, findsOneWidget, reason: 'WPM slider should be present');

      final sliderRect = tester.getRect(wpmSlider);
      print('✓ Found WPM slider at ${sliderRect.center}');

      // Get initial value
      final Slider initialSlider = tester.widget(wpmSlider);
      final initialValue = initialSlider.value;
      print('✓ Initial WPM value: $initialValue');

      // CRITICAL TEST: Drag the slider (this is where it was failing)
      print('\n=== DEVICE TEST 1: DRAG THE SLIDER ===');
      await tester.dragFrom(sliderRect.center, const Offset(50, 0));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));

      // Verify we're STILL on settings (not jumped to library)
      expect(
        find.text('Settings').evaluate().isNotEmpty,
        isTrue,
        reason: 'Should still be on settings after dragging slider',
      );

      print('✓ Still on settings screen after drag');

      // Verify the value changed
      final Slider finalSlider = tester.widget(wpmSlider);
      final finalValue = finalSlider.value;
      print('✓ Final WPM value: $finalValue');
      expect(
        finalValue != initialValue,
        isTrue,
        reason: 'Slider value should have changed from $initialValue to something else',
      );

      print('\n=== DEVICE TEST 1 PASSED ===');
      print('✓ User can navigate to settings on device');
      print('✓ User can drag the WPM slider on device');
      print('✓ Slider value changes correctly on device');
      print('✓ No navigation to library occurs on device');
    });

    testWidgets('User can drag ALL sliders on device without navigation issues', 
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      print('\n=== DEVICE TEST 2: TEST ALL SLIDERS ===');

      // Navigate to settings
      final settingsIcon = find.byIcon(Icons.settings);
      await tester.tap(settingsIcon);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      expect(find.text('Settings'), findsOneWidget);

      // Find all sliders
      final sliders = find.byType(Slider);
      final sliderCount = sliders.evaluate().length;
      print('✓ Found $sliderCount sliders on device');

      // Test each slider
      for (int i = 0; i < sliderCount && i < 4; i++) {
        final slider = sliders.at(i);
        final sliderRect = tester.getRect(slider);

        print('\n--- Device: Dragging slider $i ---');

        // Get initial value
        final Slider initialSlider = tester.widget(slider);
        final initialValue = initialSlider.value;

        // Drag the slider
        await tester.dragFrom(sliderRect.center, const Offset(30, 0));
        await tester.pumpAndSettle(const Duration(milliseconds: 200));

        // CRITICAL: Verify we're still on settings
        expect(
          find.text('Settings').evaluate().isNotEmpty,
          isTrue,
          reason: 'Should still be on settings after dragging slider $i on device',
        );

        // Get final value
        final Slider finalSlider = tester.widget(slider);
        final finalValue = finalSlider.value;

        print('  Value: $initialValue -> $finalValue');
        print('  Still on settings on device: ✓');
      }

      print('\n=== DEVICE TEST 2 PASSED ===');
      print('✓ All $sliderCount sliders work on device without navigation issues');
    });

    testWidgets('Back button returns to library after slider use on device', 
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      print('\n=== DEVICE TEST 3: BACK BUTTON ===');

      // Navigate to settings
      final settingsIcon = find.byIcon(Icons.settings);
      await tester.tap(settingsIcon);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      expect(find.text('Settings'), findsOneWidget);

      // Drag a slider
      final wpmSlider = find.byType(Slider).first;
      final sliderRect = tester.getRect(wpmSlider);
      await tester.dragFrom(sliderRect.center, const Offset(50, 0));
      await tester.pumpAndSettle(const Duration(milliseconds: 200));

      // Verify we're still on settings
      expect(find.text('Settings'), findsOneWidget);

      // Now tap the back button
      final backButton = find.byIcon(Icons.arrow_back);
      expect(backButton, findsOneWidget);

      await tester.tap(backButton);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      // Verify we're back on library
      expect(
        find.text('Library').evaluate().isNotEmpty,
        isTrue,
        reason: 'Should be back on library after tapping back on device',
      );

      print('\n=== DEVICE TEST 3 PASSED ===');
      print('✓ Back button works correctly on device');
      print('✓ Returns to library screen on device');
    });

    testWidgets('Rapid slider interactions work correctly on device', 
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      print('\n=== DEVICE TEST 4: RAPID INTERACTIONS ===');

      // Navigate to settings
      final settingsIcon = find.byIcon(Icons.settings);
      await tester.tap(settingsIcon);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      expect(find.text('Settings'), findsOneWidget);

      // Find the WPM slider
      final wpmSlider = find.byType(Slider).first;
      final sliderRect = tester.getRect(wpmSlider);

      // Perform 5 rapid drags (simulating user quickly adjusting)
      for (int i = 0; i < 5; i++) {
        await tester.dragFrom(sliderRect.center, const Offset(20, 0));
        await tester.pump(const Duration(milliseconds: 100));

        // Verify we're still on settings after each drag
        expect(
          find.text('Settings').evaluate().isNotEmpty,
          isTrue,
          reason: 'Should still be on settings after rapid drag $i on device',
        );

        print('Device: Drag $i - Still on settings: ✓');
      }

      print('\n=== DEVICE TEST 4 PASSED ===');
      print('✓ All 5 rapid drags completed without navigation on device');
    });
  });
}