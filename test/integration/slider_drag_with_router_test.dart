import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'package:monoword/app/router.dart';

/// Test to reproduce the slider navigation bug by actually dragging sliders.
void main() {
  late GoRouter router;

  setUp(() {
    router = createRouter();
  });

  testWidgets('Drag WPM slider with GoRouter - should stay on settings', 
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

    // Verify we're on settings
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Default WPM'), findsOneWidget);

    print('\n=== BEFORE DRAG ===');
    print('On settings: ${find.text('Settings').evaluate().isNotEmpty}');

    // Find the WPM slider
    final wpmSlider = find.byType(Slider).first;
    expect(wpmSlider, findsOneWidget);

    final sliderRect = tester.getRect(wpmSlider);
    print('Slider position: ${sliderRect.center}');

    // Get initial value
    final Slider initialSlider = tester.widget(wpmSlider);
    final initialValue = initialSlider.value;
    print('Initial value: $initialValue');

    // Drag the slider
    await tester.dragFrom(sliderRect.center, const Offset(50, 0));
    
    // Pump to allow any navigation or animations
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    print('\n=== AFTER DRAG ===');
    print('On settings: ${find.text('Settings').evaluate().isNotEmpty}');

    // Get final value
    final Slider finalSlider = tester.widget(wpmSlider);
    final finalValue = finalSlider.value;
    print('Final value: $finalValue');
    print('Value changed: ${finalValue != initialValue}');

    // CRITICAL: Should still be on settings
    expect(
      find.text('Settings').evaluate().isNotEmpty,
      isTrue,
      reason: 'Should still be on settings screen after dragging slider',
    );
    
    expect(
      find.text('Default WPM').evaluate().isNotEmpty,
      isTrue,
      reason: 'Default WPM should still be visible',
    );

    // Value should have changed
    expect(
      finalValue != initialValue,
      isTrue,
      reason: 'Slider value should have changed after drag',
    );
  });

  testWidgets('Drag multiple sliders with GoRouter', 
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
    print('\nFound $sliderCount sliders');

    // Test first 3 sliders
    for (int i = 0; i < sliderCount && i < 3; i++) {
      final slider = sliders.at(i);
      final sliderRect = tester.getRect(slider);
      
      print('\n--- Dragging slider $i ---');
      
      // Drag the slider
      await tester.dragFrom(sliderRect.center, const Offset(30, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Check we're still on settings
      final onSettings = find.text('Settings').evaluate().isNotEmpty;
      print('On settings after drag $i: $onSettings');

      expect(
        onSettings,
        isTrue,
        reason: 'Should still be on settings after dragging slider $i',
      );
    }
  });
}
