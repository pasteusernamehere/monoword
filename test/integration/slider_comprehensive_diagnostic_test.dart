import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'package:monoword/app/router.dart';

/// Comprehensive diagnostic test to identify potential slider navigation issues.
/// Tests various interaction patterns that might occur on real devices.
void main() {
  late GoRouter router;

  setUp(() {
    router = createRouter();
  });

  group('Slider Diagnostic Tests', () {
    testWidgets('Test 1: Fast successive slider drags', 
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      router.go('/settings');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final wpmSlider = find.byType(Slider).first;
      final sliderRect = tester.getRect(wpmSlider);

      // Perform 5 rapid drags
      for (int i = 0; i < 5; i++) {
        await tester.dragFrom(sliderRect.center, const Offset(20, 0));
        await tester.pump(const Duration(milliseconds: 10));
        
        final onSettings = find.text('Settings').evaluate().isNotEmpty;
        
        if (!onSettings) {
          fail('Navigated away after drag $i');
        }
      }

      expect(find.text('Settings'), findsOneWidget);
    });

    testWidgets('Test 2: Slider drag with slight vertical movement', 
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      router.go('/settings');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final wpmSlider = find.byType(Slider).first;
      final sliderRect = tester.getRect(wpmSlider);

      // Drag with slight vertical movement (simulating imperfect touch)
      await tester.dragFrom(
        sliderRect.center,
        const Offset(50, 5), // Slight downward movement
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Settings'), findsOneWidget);
    });

    testWidgets('Test 3: Touch near slider edge', 
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      router.go('/settings');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final wpmSlider = find.byType(Slider).first;
      final sliderRect = tester.getRect(wpmSlider);

      // Touch near the top edge of the slider
      final edgePoint = Offset(sliderRect.center.dx, sliderRect.top + 5);

      await tester.dragFrom(edgePoint, const Offset(50, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Settings'), findsOneWidget);
    });

    testWidgets('Test 4: Multiple sliders in quick succession', 
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      router.go('/settings');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final sliders = find.byType(Slider);
      final sliderCount = sliders.evaluate().length;

      // Quickly drag each slider
      for (int i = 0; i < sliderCount && i < 3; i++) {
        final slider = sliders.at(i);
        final sliderRect = tester.getRect(slider);
        
        await tester.dragFrom(sliderRect.center, const Offset(30, 0));
        await tester.pump(const Duration(milliseconds: 50));
        
        final onSettings = find.text('Settings').evaluate().isNotEmpty;
        
        if (!onSettings) {
          fail('Navigated away after slider $i');
        }
      }

      expect(find.text('Settings'), findsOneWidget);
    });

    testWidgets('Test 5: Scroll then drag slider', 
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      router.go('/settings');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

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

      expect(find.text('Settings'), findsOneWidget);
    });

    testWidgets('Test 6: Check widget hierarchy around sliders', 
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      router.go('/settings');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final wpmSlider = find.byType(Slider).first;
      
      // Check ancestors
      final listTileAncestors = find.ancestor(
        of: wpmSlider,
        matching: find.byType(ListTile),
      );

      final gestureDetectors = find.ancestor(
        of: wpmSlider,
        matching: find.byType(GestureDetector),
      );

      // Check if there are any tap handlers in the hierarchy
      final inkWells = find.ancestor(
        of: wpmSlider,
        matching: find.byType(InkWell),
      );

      expect(find.text('Settings'), findsOneWidget);
    });
  });
}
