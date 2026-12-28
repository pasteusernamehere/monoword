import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:monoword/main.dart' as app;

/// Integration test with detailed logging to diagnose slider navigation bug.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('DIAGNOSTIC: Capture what happens during slider drag', 
      (WidgetTester tester) async {
    print('\n=== STARTING DIAGNOSTIC TEST ===');
    
    app.main();
    await tester.pumpAndSettle(const Duration(seconds: 2));

    print('\n=== STEP 1: ON LIBRARY ===');
    expect(find.text('Library'), findsOneWidget);
    print('Found Library text: ${find.text('Library').evaluate().length} widgets');

    // Tap settings icon
    final settingsIcon = find.byIcon(Icons.settings);
    print('Found settings icon: ${settingsIcon.evaluate().length} widgets');
    
    await tester.tap(settingsIcon);
    await tester.pumpAndSettle(const Duration(milliseconds: 500));

    print('\n=== STEP 2: ON SETTINGS ===');
    expect(find.text('Settings'), findsOneWidget);
    print('Found Settings text: ${find.text('Settings').evaluate().length} widgets');
    print('Found Reading Speed: ${find.text('Reading Speed').evaluate().length} widgets');

    // Find the WPM slider
    final wpmSlider = find.byType(Slider).first;
    expect(wpmSlider, findsOneWidget);
    
    final sliderRect = tester.getRect(wpmSlider);
    print('WPM slider found at: $sliderRect');
    print('WPM slider center: ${sliderRect.center}');

    // Get initial value
    final Slider initialSlider = tester.widget(wpmSlider);
    print('Initial WPM value: ${initialSlider.value}');
    print('Initial WPM min: ${initialSlider.min}');
    print('Initial WPM max: ${initialSlider.max}');

    print('\n=== STEP 3: BEFORE DRAG ===');
    print('Settings visible: ${find.text('Settings').evaluate().isNotEmpty}');
    print('Library visible: ${find.text('Library').evaluate().isNotEmpty}');

    // CRITICAL: Drag the slider with detailed logging
    print('\n=== STEP 4: DRAGGING SLIDER ===');
    print('Drag start position: ${sliderRect.center}');
    print('Drag offset: Offset(50, 0)');
    
    await tester.dragFrom(sliderRect.center, const Offset(50, 0));
    
    print('Drag completed, pumping...');
    await tester.pump();
    print('After first pump');
    
    await tester.pump(const Duration(milliseconds: 100));
    print('After 100ms pump');
    
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
    print('After pumpAndSettle');

    print('\n=== STEP 5: AFTER DRAG ===');
    print('Settings visible: ${find.text('Settings').evaluate().isNotEmpty}');
    print('Library visible: ${find.text('Library').evaluate().isNotEmpty}');
    print('Reading Speed visible: ${find.text('Reading Speed').evaluate().isNotEmpty}');
    print('Default WPM visible: ${find.text('Default WPM').evaluate().isNotEmpty}');

    // Check if slider still exists
    final slidersAfter = find.byType(Slider);
    print('Sliders after drag: ${slidersAfter.evaluate().length}');

    // Get final value if slider still exists
    if (slidersAfter.evaluate().isNotEmpty) {
      final Slider finalSlider = tester.widget(slidersAfter.first);
      print('Final WPM value: ${finalSlider.value}');
      print('Value changed: ${finalSlider.value != initialSlider.value}');
    }

    // Check what screen we're on
    print('\n=== STEP 6: SCREEN DETECTION ===');
    final hasSettings = find.text('Settings').evaluate().isNotEmpty;
    final hasLibrary = find.text('Library').evaluate().isNotEmpty;
    final hasReadingSpeed = find.text('Reading Speed').evaluate().isNotEmpty;
    
    print('Has Settings: $hasSettings');
    print('Has Library: $hasLibrary');
    print('Has Reading Speed: $hasReadingSpeed');

    if (hasSettings) {
      print('\n✓ SUCCESS: Still on settings screen');
    } else if (hasLibrary) {
      print('\n✗ FAILURE: Navigated back to library');
    } else {
      print('\n? UNKNOWN: Not on settings or library');
    }

    // This will fail, but we want to see the diagnostic output
    expect(
      hasSettings,
      isTrue,
      reason: 'Should still be on settings after dragging slider',
    );
  });
}