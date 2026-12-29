import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'package:monoword/app/router.dart';

/// DEFINITIVE integration test using actual GoRouter to verify slider behavior.
/// This test navigates to settings, drags a slider, and asserts we remain on
/// the settings screen with the value changed.
void main() {
  late GoRouter router;

  setUp(() {
    router = createRouter();
  });

  testWidgets('DEFINITIVE: Drag WPM slider with GoRouter - verify no navigation', 
      (WidgetTester tester) async {
    // Setup: Create app with actual GoRouter
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(
          routerConfig: router,
        ),
      ),
    );
    
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Navigate to settings using the actual router
    router.go('/settings');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Verify we're on settings screen
    expect(find.text('Settings'), findsOneWidget,
        reason: 'Should be on settings screen after navigation');
    expect(find.text('Reading Speed'), findsOneWidget,
        reason: 'Should see Reading Speed section');
    expect(find.text('Default WPM'), findsOneWidget,
        reason: 'Should see Default WPM setting');

    // Find the WPM slider
    final wpmSlider = find.byType(Slider).first;
    expect(wpmSlider, findsOneWidget, reason: 'Should find WPM slider');

    final sliderRect = tester.getRect(wpmSlider);

    // Get initial value
    final Slider initialSlider = tester.widget(wpmSlider);
    final initialValue = initialSlider.value;

    // CRITICAL TEST: Drag the slider
    await tester.dragFrom(sliderRect.center, const Offset(50, 0));
    
    // Pump to allow any navigation or animations
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Get final value
    final Slider finalSlider = tester.widget(wpmSlider);
    final finalValue = finalSlider.value;

    // CRITICAL ASSERTIONS: Should still be on settings screen
    expect(
      find.text('Settings').evaluate().isNotEmpty,
      isTrue,
      reason: 'DEFINITIVE TEST: Should still be on settings screen after dragging slider. '
          'Current route: ${router.routerDelegate.currentConfiguration}',
    );
    
    expect(
      find.text('Reading Speed').evaluate().isNotEmpty,
      isTrue,
      reason: 'Reading Speed section should still be visible',
    );

    expect(
      find.text('Default WPM').evaluate().isNotEmpty,
      isTrue,
      reason: 'Default WPM setting should still be visible',
    );

    // Value should have changed
    expect(
      finalValue != initialValue,
      isTrue,
      reason: 'Slider value should have changed after drag',
    );
  });

  testWidgets('DEFINITIVE: Drag all sliders with GoRouter - verify no navigation', 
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
    router.go('/settings');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Find all sliders
    final sliders = find.byType(Slider);
    final sliderCount = sliders.evaluate().length;
    // Test each slider (up to 4)
    for (int i = 0; i < sliderCount && i < 4; i++) {
      final slider = sliders.at(i);
      final sliderRect = tester.getRect(slider);

      // Get initial value
      final Slider initialSlider = tester.widget(slider);
      final initialValue = initialSlider.value;

      // Drag the slider
      await tester.dragFrom(sliderRect.center, const Offset(30, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Check we're still on settings
      final onSettings = find.text('Settings').evaluate().isNotEmpty;

      // Get final value
      final Slider finalSlider = tester.widget(slider);
      final finalValue = finalSlider.value;

      expect(
        onSettings,
        isTrue,
        reason: 'DEFINITIVE TEST: Should still be on settings after dragging slider $i. '
            'Current route: ${router.routerDelegate.currentConfiguration}',
      );
    }
  });
}
