import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:monoword/features/settings/presentation/settings_screen.dart';

/// Comprehensive tests for settings screen controls.
void main() {
  group('Settings Screen - Sliders', () {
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

      // Find the WPM slider
      final wpmSlider = find.byType(Slider).first;
      expect(wpmSlider, findsOneWidget);

      // Get initial value
      Slider sliderWidget = tester.widget(wpmSlider);
      final initialValue = sliderWidget.value;

      // Drag the slider
      await tester.drag(wpmSlider, const Offset(50, 0));
      await tester.pumpAndSettle();

      // Verify we're still on settings screen
      expect(find.text('Settings'), findsOneWidget);
      
      // Verify slider value changed
      sliderWidget = tester.widget(wpmSlider);
      expect(sliderWidget.value, isNot(equals(initialValue)));
    });

    testWidgets('Multiple sliders can be adjusted', 
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Get all sliders
      final sliders = find.byType(Slider);
      expect(sliders, findsWidgets);

      // Adjust first slider
      await tester.drag(sliders.first, const Offset(30, 0));
      await tester.pumpAndSettle();

      // Verify still on settings
      expect(find.text('Settings'), findsOneWidget);

      // Adjust second slider
      if (sliders.evaluate().length > 1) {
        await tester.drag(sliders.at(1), const Offset(-30, 0));
        await tester.pumpAndSettle();

        // Verify still on settings
        expect(find.text('Settings'), findsOneWidget);
      }
    });
  });

  group('Settings Screen - Sections', () {
    testWidgets('Reading Speed section is present', 
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Reading Speed'), findsOneWidget);
    });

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

      expect(find.text('Appearance'), findsOneWidget);
    });

    testWidgets('All major sections can be accessed by scrolling', 
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify initial sections
      expect(find.text('Reading Speed'), findsOneWidget);
      expect(find.text('Appearance'), findsOneWidget);

      // Scroll to see more sections
      await tester.fling(find.byType(ListView), const Offset(0, -500), 1000);
      await tester.pumpAndSettle();

      // Should have accessed more sections
      final hasMoreSections = 
        find.text('ORP Settings').evaluate().isNotEmpty ||
        find.text('Advanced').evaluate().isNotEmpty ||
        find.text('Reset').evaluate().isNotEmpty;
      
      expect(hasMoreSections, isTrue);
    });
  });

  group('Settings Screen - Controls', () {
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

      // Find font size related text
      expect(find.textContaining('pt'), findsWidgets);
    });

    testWidgets('Font Family dropdown is present', 
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find dropdown buttons
      final dropdowns = find.byType(DropdownButton<String>);
      expect(dropdowns, findsWidgets);
    });

    testWidgets('WPM Bounds section is present', 
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('WPM Bounds'), findsOneWidget);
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
      expect(
        tester.widget<IconButton>(
          find.ancestor(of: backButton, matching: find.byType(IconButton))
        ).onPressed,
        isNotNull
      );
    });
  });

  group('Settings Screen - Scrollable Content', () {
    testWidgets('Can scroll through all settings', 
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Scroll down multiple times
      for (int i = 0; i < 3; i++) {
        await tester.fling(find.byType(ListView), const Offset(0, -300), 1000);
        await tester.pumpAndSettle();
      }

      // Should still be on settings screen
      expect(find.text('Settings'), findsOneWidget);
    });

    testWidgets('Color picker sections are accessible', 
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Scroll to find color sections
      await tester.scrollUntilVisible(
        find.text('Background Color'),
        100.0,
      );

      // Verify color sections exist
      expect(find.text('Background Color'), findsOneWidget);
      expect(find.text('Text Color'), findsOneWidget);
    });
  });
}