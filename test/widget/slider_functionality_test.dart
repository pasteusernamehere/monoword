import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:monoword/features/settings/presentation/settings_screen.dart';
import 'package:monoword/features/settings/application/settings_controller.dart';

/// Test to verify sliders work correctly without navigation issues.
void main() {
  testWidgets('WPM slider updates value without side effects', 
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify we're on settings screen
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Default WPM'), findsOneWidget);

    // Find the WPM slider
    final wpmSlider = find.byType(Slider).first;
    expect(wpmSlider, findsOneWidget);

    // Get initial value
    Slider sliderWidget = tester.widget(wpmSlider);
    final initialValue = sliderWidget.value;
    print('Initial WPM value: $initialValue');

    // Drag the slider to the right
    await tester.drag(wpmSlider, const Offset(100, 0));
    await tester.pumpAndSettle();

    // Verify we're still on settings screen
    expect(find.text('Settings'), findsOneWidget,
        reason: 'Should still be on settings screen');
    expect(find.text('Default WPM'), findsOneWidget,
        reason: 'WPM setting should still be visible');

    // Verify the value changed
    sliderWidget = tester.widget(wpmSlider);
    final newValue = sliderWidget.value;
    print('New WPM value: $newValue');
    
    expect(newValue, isNot(equals(initialValue)),
        reason: 'Slider value should have changed');
  });

  testWidgets('Font size slider is present and accessible', 
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Find the font size slider (second slider)
    final fontSizeSlider = find.byType(Slider).at(1);
    expect(fontSizeSlider, findsOneWidget);

    // Verify it's accessible
    final sliderRect = tester.getRect(fontSizeSlider);
    expect(sliderRect.width, greaterThan(0));
    
    print('Font size slider found at: ${sliderRect.center}');
  });

  testWidgets('All sliders can be adjusted in sequence', 
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Get all sliders
    final sliders = find.byType(Slider);
    final sliderCount = sliders.evaluate().length;
    print('Found $sliderCount sliders');

    expect(sliderCount, greaterThanOrEqualTo(2));

    // Adjust each slider in sequence
    for (int i = 0; i < sliderCount && i < 3; i++) {
      final slider = sliders.at(i);
      
      // Drag the slider
      await tester.drag(slider, const Offset(30, 0));
      await tester.pumpAndSettle();

      // Verify we're still on settings
      expect(find.text('Settings'), findsOneWidget,
          reason: 'Should still be on settings after adjusting slider $i');
      
      print('Successfully adjusted slider $i');
    }
  });
}
