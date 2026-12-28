import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'package:monoword/app/router.dart';

/// Integration test to reproduce the slider navigation bug with real GoRouter.
/// This test uses the actual app router configuration to match real-world behavior.
void main() {
  late GoRouter router;

  setUp(() {
    router = createRouter();
  });

  group('Settings Slider Navigation Bug Investigation', () {
    testWidgets('Navigate to settings and verify sliders exist', 
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            routerConfig: router,
          ),
        ),
      );
      
      // Use pump instead of pumpAndSettle to avoid timeout
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Navigate to settings using the router
      router.go('/settings');
      
      // Pump a few times to allow navigation
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Verify we're on settings screen
      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Reading Speed'), findsOneWidget);
      
      // Verify sliders exist
      final sliders = find.byType(Slider);
      expect(sliders, findsWidgets);
      
      print('Found ${sliders.evaluate().length} sliders on settings screen');
    });

    testWidgets('Settings screen is stable - no unexpected navigation', 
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
      
      // Wait a bit and check we're still there
      await tester.pump(const Duration(seconds: 1));
      
      expect(
        find.text('Settings').evaluate().isNotEmpty,
        isTrue,
        reason: 'Should remain on settings screen without user interaction',
      );
    });
  });
}
