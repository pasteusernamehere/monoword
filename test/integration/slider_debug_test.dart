import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'package:monoword/app/router.dart';
import 'package:monoword/features/settings/presentation/settings_screen.dart';

/// Debug test to investigate slider navigation issues on actual devices.
/// This test adds detailed logging to track what happens during slider interactions.
void main() {
  late GoRouter router;

  setUp(() {
    router = createRouter();
  });

  testWidgets('Debug: Track all gestures and navigation during slider use', 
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

    print('\n=== INITIAL STATE ===');
    print('Current route: ${router.routerDelegate.currentConfiguration}');
    print('Settings visible: ${find.text('Settings').evaluate().isNotEmpty}');

    // Find the WPM slider
    final wpmSlider = find.byType(Slider).first;
    expect(wpmSlider, findsOneWidget);

    final sliderRect = tester.getRect(wpmSlider);
    print('\n=== SLIDER INFO ===');
    print('Slider rect: $sliderRect');
    print('Slider center: ${sliderRect.center}');
    print('Slider size: ${sliderRect.size}');

    // Check what's at the slider position
    print('\n=== WIDGET TREE AT SLIDER ===');
    final widgetsAtPosition = tester.widgetList<Widget>(
      find.ancestor(of: wpmSlider, matching: find.byType(ListTile)),
    );
    for (var widget in widgetsAtPosition) {
      print('Found ancestor: ${widget.runtimeType}');
    }

    // Get initial value
    final Slider initialSlider = tester.widget(wpmSlider);
    print('\n=== INITIAL VALUE ===');
    print('WPM value: ${initialSlider.value}');

    // Simulate a touch down event
    print('\n=== SIMULATING TOUCH DOWN ===');
    final gesture = await tester.startGesture(sliderRect.center);
    await tester.pump();
    
    print('After touch down:');
    print('  Settings visible: ${find.text('Settings').evaluate().isNotEmpty}');
    print('  Route: ${router.routerDelegate.currentConfiguration}');

    // Move the gesture (drag)
    print('\n=== SIMULATING DRAG ===');
    await gesture.moveBy(const Offset(50, 0));
    await tester.pump();
    
    print('After drag move:');
    print('  Settings visible: ${find.text('Settings').evaluate().isNotEmpty}');
    print('  Route: ${router.routerDelegate.currentConfiguration}');

    // Complete the gesture
    print('\n=== COMPLETING GESTURE ===');
    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    print('After gesture complete:');
    print('  Settings visible: ${find.text('Settings').evaluate().isNotEmpty}');
    print('  Route: ${router.routerDelegate.currentConfiguration}');

    // Get final value
    final Slider finalSlider = tester.widget(wpmSlider);
    print('\n=== FINAL VALUE ===');
    print('WPM value: ${finalSlider.value}');
    print('Value changed: ${finalSlider.value != initialSlider.value}');

    // Assertions
    expect(
      find.text('Settings').evaluate().isNotEmpty,
      isTrue,
      reason: 'Should still be on settings screen after slider interaction',
    );
  });

  testWidgets('Debug: Check for accidental back button triggers', 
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

    print('\n=== CHECKING BACK BUTTON ===');
    
    // Find the back button
    final backButton = find.byIcon(Icons.arrow_back);
    expect(backButton, findsOneWidget);
    
    final backButtonRect = tester.getRect(backButton);
    print('Back button rect: $backButtonRect');
    print('Back button center: ${backButtonRect.center}');

    // Find the first slider
    final wpmSlider = find.byType(Slider).first;
    final sliderRect = tester.getRect(wpmSlider);
    print('Slider rect: $sliderRect');
    print('Slider center: ${sliderRect.center}');

    // Check if they overlap
    final overlaps = backButtonRect.overlaps(sliderRect);
    print('\n=== OVERLAP CHECK ===');
    print('Back button and slider overlap: $overlaps');

    if (overlaps) {
      print('⚠️  WARNING: Back button and slider overlap!');
      print('This could cause accidental back button triggers.');
    } else {
      print('✓ No overlap between back button and slider');
    }

    // Check vertical distance
    final verticalDistance = (sliderRect.center.dy - backButtonRect.center.dy).abs();
    print('\nVertical distance between centers: $verticalDistance px');
    
    if (verticalDistance < 50) {
      print('⚠️  WARNING: Back button is very close to slider vertically');
    }
  });
}
