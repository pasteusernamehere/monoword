import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:material_ui/material_ui.dart';

import 'package:monoword/main.dart' as app;

/// Integration test with detailed logging to diagnose slider navigation bug.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('DIAGNOSTIC: Capture what happens during slider drag', 
      (WidgetTester tester) async {
    app.main();
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.text('Library'), findsOneWidget);

    // Tap settings icon
    final settingsIcon = find.byIcon(Icons.settings);
    
    await tester.tap(settingsIcon);
    await tester.pumpAndSettle(const Duration(milliseconds: 500));

    expect(find.text('Settings'), findsOneWidget);

    // Find the WPM slider
    final wpmSlider = find.byType(Slider).first;
    expect(wpmSlider, findsOneWidget);
    
    final sliderRect = tester.getRect(wpmSlider);

    // CRITICAL: Drag the slider with detailed logging
    await tester.dragFrom(sliderRect.center, const Offset(50, 0));
    
    await tester.pump();
    
    await tester.pump(const Duration(milliseconds: 100));
    
    await tester.pumpAndSettle(const Duration(milliseconds: 300));

    // Check what screen we're on
    final hasSettings = find.text('Settings').evaluate().isNotEmpty;

    // This will fail, but we want to see the diagnostic output
    expect(
      hasSettings,
      isTrue,
      reason: 'Should still be on settings after dragging slider',
    );
  });
}