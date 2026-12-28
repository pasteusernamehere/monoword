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

      print('\n=== TEST 1: Fast successive drags ===');

      // Perform 5 rapid drags
      for (int i = 0; i < 5; i++) {
        await tester.dragFrom(sliderRect.center, const Offset(20, 0));
        await tester.pump(const Duration(milliseconds: 10));
        
        final onSettings = find.text('Settings').evaluate().isNotEmpty;
        print('Drag $i - on settings: $onSettings');
        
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

      print('\n=== TEST 2: Drag with vertical movement ===');

      // Drag with slight vertical movement (simulating imperfect touch)
      await tester.dragFrom(
        sliderRect.center,
        const Offset(50, 5), // Slight downward movement
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      print('After drag with vertical movement:');
      print('  On settings: ${find.text('Settings').evaluate().isNotEmpty}');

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

      print('\n=== TEST 3: Touch near edge ===');

      // Touch near the top edge of the slider
      final edgePoint = Offset(sliderRect.center.dx, sliderRect.top + 5);
      print('Touching at edge point: $edgePoint');

      await tester.dragFrom(edgePoint, const Offset(50, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      print('After edge drag:');
      print('  On settings: ${find.text('Settings').evaluate().isNotEmpty}');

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

      print('\n=== TEST 4: Multiple sliders ===');
      print('Found $sliderCount sliders');

      // Quickly drag each slider
      for (int i = 0; i < sliderCount && i < 3; i++) {
        final slider = sliders.at(i);
        final sliderRect = tester.getRect(slider);
        
        await tester.dragFrom(sliderRect.center, const Offset(30, 0));
        await tester.pump(const Duration(milliseconds: 50));
        
        final onSettings = find.text('Settings').evaluate().isNotEmpty;
        print('Slider $i - on settings: $onSettings');
        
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

      print('\n=== TEST 5: Scroll then drag ===');

      // First scroll down a bit
      await tester.fling(find.byType(ListView), const Offset(0, -100), 1000);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      print('After scroll - on settings: ${find.text('Settings').evaluate().isNotEmpty}');

      // Then drag a slider
      final wpmSlider = find.byType(Slider).first;
      final sliderRect = tester.getRect(wpmSlider);

      await tester.dragFrom(sliderRect.center, const Offset(50, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      print('After drag - on settings: ${find.text('Settings').evaluate().isNotEmpty}');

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

      print('\n=== TEST 6: Widget hierarchy ===');

      final wpmSlider = find.byType(Slider).first;
      
      // Check ancestors
      final listTileAncestors = find.ancestor(
        of: wpmSlider,
        matching: find.byType(ListTile),
      );
      print('ListTile ancestors: ${listTileAncestors.evaluate().length}');

      final gestureDetectors = find.ancestor(
        of: wpmSlider,
        matching: find.byType(GestureDetector),
      );
      print('GestureDetector ancestors: ${gestureDetectors.evaluate().length}');

      // Check if there are any tap handlers in the hierarchy
      final inkWells = find.ancestor(
        of: wpmSlider,
        matching: find.byType(InkWell),
      );
      print('InkWell ancestors: ${inkWells.evaluate().length}');

      expect(find.text('Settings'), findsOneWidget);
    });
  });
}
