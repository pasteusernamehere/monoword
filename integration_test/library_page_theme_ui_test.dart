import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:monoword/main.dart' as app;
import 'package:monoword/app/theme/reading_themes.dart';

/// UI integration test to verify Library page elements respect theme selection.
/// This test validates that the gear icon, import book button, and Library text
/// actually change colors when a theme is selected.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Library Page Theme UI Verification', () {
    testWidgets('Dracula theme changes Library page element colors', 
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Get Dracula theme colors for comparison
      final draculaColors = ReadingThemes.draculaDark();

      // Verify initial state - Library title should exist
      expect(find.text('Library'), findsOneWidget);

      // Navigate to Settings
      await tester.tap(find.byIcon(Icons.settings));
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      // Find and tap the Theme dropdown
      await tester.scrollUntilVisible(find.text('Theme'), 100.0);
      await tester.pumpAndSettle();

      final themeDropdown = find.byType(DropdownButton<String>).first;
      await tester.tap(themeDropdown);
      await tester.pumpAndSettle();

      // Select Dracula theme
      await tester.tap(find.text('Dracula').last);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      // Navigate back to Library
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      // Now verify the elements have Dracula colors

      // 1. Check Library title text color
      final libraryTitle = find.text('Library');
      expect(libraryTitle, findsOneWidget);
      
      final titleWidget = tester.widget<Text>(libraryTitle);
      final titleContext = tester.element(libraryTitle);
      final currentTheme = Theme.of(titleContext);
      
      // The title should use the theme's onSurface color
      expect(
        titleWidget.style?.color,
        equals(draculaColors.onSurface),
        reason: 'Library title should use Dracula onSurface color',
      );

      // 2. Check settings icon color
      final settingsIcon = find.byIcon(Icons.settings);
      expect(settingsIcon, findsOneWidget);
      
      final iconWidget = tester.widget<Icon>(settingsIcon);
      expect(
        iconWidget.color,
        equals(draculaColors.onSurface),
        reason: 'Settings icon should use Dracula onSurface color',
      );

      // 3. Check Import Book FAB
      final fabFinder = find.text('Import Book');
      expect(fabFinder, findsOneWidget);
      
      // Find the FAB's icon and label
      final fabIcon = find.descendant(
        of: find.byType(FloatingActionButton),
        matching: find.byIcon(Icons.add),
      );
      expect(fabIcon, findsOneWidget);
      
      final fabIconWidget = tester.widget<Icon>(fabIcon);
      expect(
        fabIconWidget.color,
        equals(draculaColors.onPrimaryContainer),
        reason: 'Import Book FAB icon should use Dracula onPrimaryContainer color',
      );

      // 4. Verify the Scaffold background is Dracula's surface color
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(
        scaffold.backgroundColor,
        equals(draculaColors.surface),
        reason: 'Library Scaffold should use Dracula surface color',
      );

      // 5. Verify the current theme is actually Dracula
      expect(
        currentTheme.colorScheme.surface,
        equals(draculaColors.surface),
        reason: 'App should be using Dracula theme after selection',
      );
    });

    testWidgets('Solarized Light theme changes Library page element colors', 
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Get Solarized Light theme colors for comparison
      final solarizedColors = ReadingThemes.solarizedLight();

      // Navigate to Settings
      await tester.tap(find.byIcon(Icons.settings));
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      // Find and tap the Theme dropdown
      await tester.scrollUntilVisible(find.text('Theme'), 100.0);
      await tester.pumpAndSettle();

      final themeDropdown = find.byType(DropdownButton<String>).first;
      await tester.tap(themeDropdown);
      await tester.pumpAndSettle();

      // Select Solarized Light theme
      await tester.tap(find.text('Solarized Light').last);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      // Navigate back to Library
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      // Verify the elements have Solarized Light colors

      // 1. Check Library title text color
      final libraryTitle = find.text('Library');
      final titleWidget = tester.widget<Text>(libraryTitle);
      
      expect(
        titleWidget.style?.color,
        equals(solarizedColors.onSurface),
        reason: 'Library title should use Solarized Light onSurface color',
      );

      // 2. Check settings icon color
      final settingsIcon = find.byIcon(Icons.settings);
      final iconWidget = tester.widget<Icon>(settingsIcon);
      
      expect(
        iconWidget.color,
        equals(solarizedColors.onSurface),
        reason: 'Settings icon should use Solarized Light onSurface color',
      );

      // 3. Verify the Scaffold background is Solarized Light's surface color
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(
        scaffold.backgroundColor,
        equals(solarizedColors.surface),
        reason: 'Library Scaffold should use Solarized Light surface color',
      );

      // 4. Verify it's a light theme (high luminance)
      final surface = solarizedColors.surface;
      final r = (surface.r * 255.0).round().clamp(0, 255);
      final g = (surface.g * 255.0).round().clamp(0, 255);
      final b = (surface.b * 255.0).round().clamp(0, 255);
      final luminance = (r * 0.299 + g * 0.587 + b * 0.114);
      
      expect(luminance, greaterThan(128),
          reason: 'Solarized Light should have a bright background');
    });

    testWidgets('Theme change persists after navigation', 
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Select Nord theme (dark-only)
      await tester.tap(find.byIcon(Icons.settings));
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      await tester.scrollUntilVisible(find.text('Theme'), 100.0);
      await tester.pumpAndSettle();

      final themeDropdown = find.byType(DropdownButton<String>).first;
      await tester.tap(themeDropdown);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Nord').last);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      // Navigate back to Library
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      // Verify we're on Library with Nord theme
      final libraryTitle = find.text('Library');
      expect(libraryTitle, findsOneWidget);

      final titleContext = tester.element(libraryTitle);
      final currentTheme = Theme.of(titleContext);
      final nordColors = ReadingThemes.nordDark();

      // Verify the theme is Nord
      expect(
        currentTheme.colorScheme.surface,
        equals(nordColors.surface),
        reason: 'Library should use Nord theme after selection',
      );

      // Navigate away and back
      await tester.tap(find.byIcon(Icons.settings));
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      // Verify theme persisted
      final newContext = tester.element(find.text('Library'));
      final newTheme = Theme.of(newContext);

      expect(
        newTheme.colorScheme.surface,
        equals(nordColors.surface),
        reason: 'Nord theme should persist after navigation',
      );
    });
  });
}