import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'package:monoword/app/router.dart';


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

    // Find the WPM slider
    final wpmSlider = find.byType(Slider).first;
    expect(wpmSlider, findsOneWidget);

    final sliderRect = tester.getRect(wpmSlider);

    // Check what's at the slider position
    final widgetsAtPosition = tester.widgetList<Widget>(
      find.ancestor(of: wpmSlider, matching: find.byType(ListTile)),
    );

    // Get initial value
    final Slider initialSlider = tester.widget(wpmSlider);

    // Simulate a touch down event
    final gesture = await tester.startGesture(sliderRect.center);
    await tester.pump();

    // Move the gesture (drag)
    await gesture.moveBy(const Offset(50, 0));
    await tester.pump();

    // Complete the gesture
    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Get final value
    final Slider finalSlider = tester.widget(wpmSlider);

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

    // Find the back button
    final backButton = find.byIcon(Icons.arrow_back);
    expect(backButton, findsOneWidget);
    
    final backButtonRect = tester.getRect(backButton);

    // Find the first slider
    final wpmSlider = find.byType(Slider).first;
    final sliderRect = tester.getRect(wpmSlider);

    // Check if they overlap
    final overlaps = backButtonRect.overlaps(sliderRect);

    if (overlaps) {
      fail('Back button and slider overlap - this could cause accidental back button triggers');
    }

    // Check vertical distance
    final verticalDistance = (sliderRect.center.dy - backButtonRect.center.dy).abs();
    
    if (verticalDistance < 50) {
      fail('Back button is very close to slider vertically ($verticalDistance px)');
    }
  });
}
