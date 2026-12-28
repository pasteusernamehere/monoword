import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:monoword/main.dart' as app;

/// Test to see what happens immediately after slider drag, before pumping.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Check state immediately after drag', 
      (WidgetTester tester) async {
    print('\n=== TEST: IMMEDIATE STATE CHECK ===');
    
    app.main();
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // Navigate to settings
    final settingsIcon = find.byIcon(Icons.settings);
    await tester.tap(settingsIcon);
    await tester.pumpAndSettle(const Duration(milliseconds: 500));

    print('On settings: ${find.text('Settings').evaluate().isNotEmpty}');

    // Find slider
    final wpmSlider = find.byType(Slider).first;
    final sliderRect = tester.getRect(wpmSlider);

    print('About to drag slider at: ${sliderRect.center}');

    // Drag the slider
    await tester.dragFrom(sliderRect.center, const Offset(50, 0));
    
    // Check IMMEDIATELY after drag, before any pumping
    print('\n=== IMMEDIATELY AFTER DRAG (NO PUMP) ===');
    print('Settings visible: ${find.text('Settings').evaluate().isNotEmpty}');
    print('Library visible: ${find.text('Library').evaluate().isNotEmpty}');
    print('Sliders count: ${find.byType(Slider).evaluate().length}');

    // Now pump once
    await tester.pump();
    print('\n=== AFTER FIRST PUMP ===');
    print('Settings visible: ${find.text('Settings').evaluate().isNotEmpty}');
    print('Library visible: ${find.text('Library').evaluate().isNotEmpty}');
    print('Sliders count: ${find.byType(Slider).evaluate().length}');

    // Pump again
    await tester.pump(const Duration(milliseconds: 50));
    print('\n=== AFTER SECOND PUMP ===');
    print('Settings visible: ${find.text('Settings').evaluate().isNotEmpty}');
    print('Library visible: ${find.text('Library').evaluate().isNotEmpty}');
    print('Sliders count: ${find.byType(Slider).evaluate().length}');

    // Final settle
    await tester.pumpAndSettle(const Duration(milliseconds: 200));
    print('\n=== AFTER PUMP AND SETTLE ===');
    print('Settings visible: ${find.text('Settings').evaluate().isNotEmpty}');
    print('Library visible: ${find.text('Library').evaluate().isNotEmpty}');
    print('Sliders count: ${find.byType(Slider).evaluate().length}');
  });
}