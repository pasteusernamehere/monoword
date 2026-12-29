import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:material_ui/material_ui.dart';

import 'package:monoword/main.dart' as app;

/// Test to see what happens immediately after slider drag, before pumping.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Check state immediately after drag', 
      (WidgetTester tester) async {
    app.main();
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // Navigate to settings
    final settingsIcon = find.byIcon(Icons.settings);
    await tester.tap(settingsIcon);
    await tester.pumpAndSettle(const Duration(milliseconds: 500));

    // Find slider
    final wpmSlider = find.byType(Slider).first;
    final sliderRect = tester.getRect(wpmSlider);

    // Drag the slider
    await tester.dragFrom(sliderRect.center, const Offset(50, 0));
    
    // Check IMMEDIATELY after drag, before any pumping
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle(const Duration(milliseconds: 200));
  });
}