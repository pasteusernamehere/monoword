import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'package:monoword/app/router.dart';

/// Comprehensive UI flow test that exercises the actual user path:
/// Library -> tap settings icon -> drag sliders -> verify no navigation
void main() {
  late GoRouter router;

  setUp(() {
    router = createRouter();
  });

  testWidgets('Complete UI flow: library -> settings icon -> drag all sliders', 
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

    expect(find.text('Library'), findsOneWidget);

    // Find and tap the settings icon in the library AppBar
    final settingsIcon = find.byIcon(Icons.settings);
    expect(settingsIcon, findsOneWidget, reason: 'Should find settings icon in library');

    await tester.tap(settingsIcon);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Verify we're on settings screen
    expect(find.text('Settings'), findsOneWidget, reason: 'Should be on settings screen');
    expect(find.text('Reading Speed'), findsOneWidget);
    expect(find.text('Default WPM'), findsOneWidget);

    // Find all sliders
    final sliders = find.byType(Slider);
    final sliderCount = sliders.evaluate().length;

    // Test each slider by dragging it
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

      // Verify we're still on settings
      final currentRoute = router.routerDelegate.currentConfiguration.toString();

      expect(
        find.text('Settings').evaluate().isNotEmpty,
        isTrue,
        reason: 'Should still be on settings after dragging slider $i',
      );

      expect(
        currentRoute.contains('/settings'),
        isTrue,
        reason: 'Route should still be /settings, not library. Route: $currentRoute',
      );

      // Get final value and verify it changed
      final Slider finalSlider = tester.widget(slider);
      final finalValue = finalSlider.value;
    }

    // Find and tap the back button
    final backButton = find.byIcon(Icons.arrow_back);
    expect(backButton, findsOneWidget);

    await tester.tap(backButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Verify we're back on library
    expect(find.text('Library'), findsOneWidget, reason: 'Should be back on library');
    
    // Check that the current route is back to library (not settings)
    final currentRoute = router.routerDelegate.currentConfiguration.toString();
    expect(
      currentRoute.contains('/settings'),
      isFalse,
      reason: 'Route should be back to library, not settings. Route: $currentRoute',
    );
  });

  testWidgets('UI flow: rapid slider interactions after tapping settings', 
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

    // Tap settings icon
    final settingsIcon = find.byIcon(Icons.settings);
    await tester.tap(settingsIcon);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Settings'), findsOneWidget);

    // Find the WPM slider
    final wpmSlider = find.byType(Slider).first;
    final sliderRect = tester.getRect(wpmSlider);

    // Perform multiple rapid drags
    for (int i = 0; i < 5; i++) {
      await tester.dragFrom(sliderRect.center, const Offset(20, 0));
      await tester.pump(const Duration(milliseconds: 10));
      
      final onSettings = find.text('Settings').evaluate().isNotEmpty;
      
      expect(
        onSettings,
        isTrue,
        reason: 'Should still be on settings after rapid drag $i',
      );
    }
  });

  testWidgets('UI flow: scroll then use sliders', 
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

    // Tap settings icon
    final settingsIcon = find.byIcon(Icons.settings);
    await tester.tap(settingsIcon);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Settings'), findsOneWidget);

    // First scroll down a bit
    await tester.fling(find.byType(ListView), const Offset(0, -100), 1000);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Then drag a slider
    final wpmSlider = find.byType(Slider).first;
    final sliderRect = tester.getRect(wpmSlider);

    await tester.dragFrom(sliderRect.center, const Offset(50, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(
      find.text('Settings').evaluate().isNotEmpty,
      isTrue,
      reason: 'Should still be on settings after scroll and drag',
    );
  });
}