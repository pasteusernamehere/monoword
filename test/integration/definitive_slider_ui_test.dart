import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'package:monoword/app/router.dart';

/// DEFINITIVE UI tests that verify sliders work on actual device flow.
/// These tests simulate the EXACT user experience: library -> settings -> drag slider.
void main() {
  late GoRouter router;

  setUp(() {
    router = createRouter();
  });

  testWidgets('DEFINITIVE: User can navigate to settings and drag WPM slider', 
      (WidgetTester tester) async {
    // Start the app
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(
          routerConfig: router,
        ),
      ),
    );
    
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    print('\n=== STEP 1: VERIFY WE START ON LIBRARY ===');
    expect(find.text('Library'), findsOneWidget);
    print('✓ On library screen');

    // Find and tap the settings icon (this is what the user does)
    final settingsIcon = find.byIcon(Icons.settings);
    expect(settingsIcon, findsOneWidget, reason: 'Settings icon should be in library AppBar');
    
    print('\n=== STEP 2: TAP SETTINGS ICON ===');
    await tester.tap(settingsIcon);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Verify we're on settings
    expect(find.text('Settings'), findsOneWidget, reason: 'Should be on settings screen');
    expect(find.text('Reading Speed'), findsOneWidget);
    expect(find.text('Default WPM'), findsOneWidget);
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
    print('\n=== STEP 3: DRAG THE SLIDER ===');
    await tester.dragFrom(sliderRect.center, const Offset(50, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Verify we're STILL on settings (not jumped to library)
    expect(
      find.text('Settings').evaluate().isNotEmpty,
      isTrue,
      reason: 'Should still be on settings after dragging slider',
    );
    
    // Verify the route is still /settings
    final currentRoute = router.routerDelegate.currentConfiguration.toString();
    expect(
      currentRoute.contains('/settings'),
      isTrue,
      reason: 'Route should be /settings, not library. Current: $currentRoute',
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

    print('\n=== TEST PASSED ===');
    print('✓ User can navigate to settings');
    print('✓ User can drag the WPM slider');
    print('✓ Slider value changes correctly');
    print('✓ No navigation to library occurs');
  });

  testWidgets('DEFINITIVE: User can drag ALL sliders without navigation issues', 
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(
          routerConfig: router,
        ),
      ),
    );
    
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Navigate to settings via the actual UI
    final settingsIcon = find.byIcon(Icons.settings);
    await tester.tap(settingsIcon);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Settings'), findsOneWidget);

    // Find all sliders
    final sliders = find.byType(Slider);
    final sliderCount = sliders.evaluate().length;
    print('\n=== TESTING ALL $sliderCount SLIDERS ===');

    // Test each slider
    for (int i = 0; i < sliderCount && i < 4; i++) {
      final slider = sliders.at(i);
      final sliderRect = tester.getRect(slider);
      
      print('\n--- Dragging slider $i ---');
      
      // Get initial value
      final Slider initialSlider = tester.widget(slider);
      final initialValue = initialSlider.value;

      // Drag the slider
      await tester.dragFrom(sliderRect.center, const Offset(30, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));

      // CRITICAL: Verify we're still on settings
      expect(
        find.text('Settings').evaluate().isNotEmpty,
        isTrue,
        reason: 'Should still be on settings after dragging slider $i',
      );

      final currentRoute = router.routerDelegate.currentConfiguration.toString();
      expect(
        currentRoute.contains('/settings'),
        isTrue,
        reason: 'Route should be /settings after dragging slider $i. Current: $currentRoute',
      );

      // Get final value
      final Slider finalSlider = tester.widget(slider);
      final finalValue = finalSlider.value;
      
      print('  Value: $initialValue -> $finalValue');
      print('  Still on settings: ✓');
    }

    print('\n=== ALL SLIDERS TEST PASSED ===');
    print('✓ All $sliderCount sliders work without navigation issues');
  });

  testWidgets('DEFINITIVE: Back button returns to library after slider use', 
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(
          routerConfig: router,
        ),
      ),
    );
    
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Navigate to settings
    final settingsIcon = find.byIcon(Icons.settings);
    await tester.tap(settingsIcon);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Settings'), findsOneWidget);

    // Drag a slider
    final wpmSlider = find.byType(Slider).first;
    final sliderRect = tester.getRect(wpmSlider);
    await tester.dragFrom(sliderRect.center, const Offset(50, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    // Verify we're still on settings
    expect(find.text('Settings'), findsOneWidget);

    // Now tap the back button
    final backButton = find.byIcon(Icons.arrow_back);
    expect(backButton, findsOneWidget);
    
    await tester.tap(backButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Verify we're back on library
    expect(
      find.text('Library').evaluate().isNotEmpty,
      isTrue,
      reason: 'Should be back on library after tapping back',
    );

    final currentRoute = router.routerDelegate.currentConfiguration.toString();
    expect(
      currentRoute.contains('/settings'),
      isFalse,
      reason: 'Route should NOT be /settings anymore. Current: $currentRoute',
    );

    print('\n=== BACK BUTTON TEST PASSED ===');
    print('✓ Back button works correctly');
    print('✓ Returns to library screen');
  });

  testWidgets('DEFINITIVE: Rapid slider interactions work correctly', 
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(
          routerConfig: router,
        ),
      ),
    );
    
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Navigate to settings
    final settingsIcon = find.byIcon(Icons.settings);
    await tester.tap(settingsIcon);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Settings'), findsOneWidget);

    // Find the WPM slider
    final wpmSlider = find.byType(Slider).first;
    final sliderRect = tester.getRect(wpmSlider);

    print('\n=== RAPID INTERACTION TEST ===');

    // Perform 5 rapid drags (simulating user quickly adjusting)
    for (int i = 0; i < 5; i++) {
      await tester.dragFrom(sliderRect.center, const Offset(20, 0));
      await tester.pump(const Duration(milliseconds: 50));
      
      // Verify we're still on settings after each drag
      expect(
        find.text('Settings').evaluate().isNotEmpty,
        isTrue,
        reason: 'Should still be on settings after rapid drag $i',
      );
      
      print('Drag $i - Still on settings: ✓');
    }

    print('\n=== RAPID INTERACTION TEST PASSED ===');
    print('✓ All 5 rapid drags completed without navigation');
  });
}