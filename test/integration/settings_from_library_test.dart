import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'package:monoword/app/router.dart';

/// Test to reproduce the slider navigation bug by simulating the exact user flow:
/// Library -> Settings -> Try to use sliders
void main() {
  late GoRouter router;

  setUp(() {
    router = createRouter();
  });

  testWidgets('Navigate from library to settings and use sliders', 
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

    // Navigate to settings (simulating tapping the settings icon in library)
    // Use push() instead of go() to maintain navigation stack
    router.push('/settings');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Verify we're on settings
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Reading Speed'), findsOneWidget);

    // Find the WPM slider
    final wpmSlider = find.byType(Slider).first;
    expect(wpmSlider, findsOneWidget);

    final sliderRect = tester.getRect(wpmSlider);

    // Get initial value
    final Slider initialSlider = tester.widget(wpmSlider);
    final initialValue = initialSlider.value;

    // CRITICAL TEST: Drag the slider (this is where the bug should occur)
    await tester.dragFrom(sliderRect.center, const Offset(50, 0));
    
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Get final value
    final Slider finalSlider = tester.widget(wpmSlider);
    final finalValue = finalSlider.value;

    // CRITICAL ASSERTIONS
    expect(
      find.text('Settings').evaluate().isNotEmpty,
      isTrue,
      reason: 'Should still be on settings screen after dragging slider. '
          'Current route: ${router.routerDelegate.currentConfiguration}',
    );
    
    // Check that the current route is still /settings (not back to library)
    final currentRoute = router.routerDelegate.currentConfiguration;
    expect(
      currentRoute.toString().contains('/settings'),
      isTrue,
      reason: 'Current route should be /settings, not library. Route: $currentRoute',
    );

    // Value should have changed
    expect(
      finalValue != initialValue,
      isTrue,
      reason: 'Slider value should have changed after drag',
    );
  });

  testWidgets('Navigate from reader to settings and use sliders', 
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

    // Navigate to a book (reader)
    router.go('/reader/test-book-id');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Navigate to settings from reader
    router.push('/settings');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Verify we're on settings
    expect(find.text('Settings'), findsOneWidget);

    // Find and drag the WPM slider
    final wpmSlider = find.byType(Slider).first;
    final sliderRect = tester.getRect(wpmSlider);

    await tester.dragFrom(sliderRect.center, const Offset(50, 0));
    
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Should still be on settings
    expect(
      find.text('Settings').evaluate().isNotEmpty,
      isTrue,
      reason: 'Should still be on settings screen after dragging slider',
    );
  });

  testWidgets('Back button from settings returns to previous screen', 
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
    router.push('/settings');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Find and tap back button
    final backButton = find.byIcon(Icons.arrow_back);
    expect(backButton, findsOneWidget);

    await tester.tap(backButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Should be back on library
    expect(
      find.text('Library').evaluate().isNotEmpty,
      isTrue,
      reason: 'Should return to library after tapping back',
    );
  });
}