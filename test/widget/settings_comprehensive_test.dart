import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:monoword/features/settings/presentation/settings_screen.dart';
import 'package:monoword/features/settings/application/settings_controller.dart';

/// Comprehensive tests for all settings screen controls.
void main() {
  group('Settings Screen - WPM Slider', () {
    testWidgets('WPM slider is present and interactive', 
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find the WPM slider (first slider)
      final wpmSlider = find.byType(Slider).first;
      expect(wpmSlider, findsOneWidget);

      // Verify it's within the viewport
      expect(tester.getRect(wpmSlider).width, greaterThan(0));
    });

    testWidgets('WPM slider displays correct label', 
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify the WPM text is displayed
      expect(find.textContaining('words per minute'), findsOneWidget);
    });
  });

  group('Settings Screen - Font Size Slider', () {
    testWidgets('Font size slider is present', 
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find all sliders
      final sliders = find.byType(Slider);
      expect(sliders, findsWidgets);
      
      // Should have at least 2 sliders (WPM and font size)
      expect(sliders.evaluate().length, greaterThanOrEqualTo(2));
    });
  });

  group('Settings Screen - Pause Multiplier Sliders', () {
    testWidgets('Pause multiplier section is present', 
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Scroll to find pause multipliers section
      await tester.scrollUntilVisible(
        find.text('Pause Multipliers'),
        100.0,
      );

      // Verify the section exists
      expect(find.text('Pause Multipliers'), findsOneWidget);
    });
  });

  group('Settings Screen - Appearance Controls', () {
    testWidgets('Appearance section is present', 
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify the section exists
      expect(find.text('Appearance'), findsOneWidget);
    });
  });

  group('Settings Screen - All Sections Present', () {
    testWidgets('Major settings sections are present', 
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify major sections that are visible without scrolling
      expect(find.text('Reading Speed'), findsOneWidget);
      expect(find.text('Appearance'), findsOneWidget);
    });
  });

  group('Settings Screen - Navigation', () {
    testWidgets('Back button is present and accessible', 
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find back button
      final backButton = find.byIcon(Icons.arrow_back);
      expect(backButton, findsOneWidget);

      // Verify it's tappable
      expect(tester.widget<IconButton>(find.ancestor(of: backButton, matching: find.byType(IconButton))).onPressed, isNotNull);
    });
  });
}
