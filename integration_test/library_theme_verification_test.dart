import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:monoword/main.dart' as app;
import 'package:monoword/app/theme/reading_themes.dart';

/// Integration test to verify Library page respects theme selection.
/// This test validates that when a user selects a theme, the Library page
/// actually changes its background color and other UI elements.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Library Theme Verification', () {
    testWidgets('Selecting Dracula theme changes Library background', 
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Get initial theme (should be System/Light by default)
      final context = tester.element(find.text('Library'));
      final initialTheme = Theme.of(context);
      final initialSurface = initialTheme.colorScheme.surface;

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

      // Verify we're back on Library and theme has changed
      expect(find.text('Library'), findsOneWidget);

      // Get the new theme
      final newContext = tester.element(find.text('Library'));
      final newTheme = Theme.of(newContext);
      final newSurface = newTheme.colorScheme.surface;

      // Verify the surface color changed to Dracula's dark color
      expect(newSurface, equals(ReadingThemes.draculaDark().surface),
          reason: 'Library background should use Dracula theme surface color');
      
      // Verify it's different from the initial theme
      expect(newSurface, isNot(equals(initialSurface)),
          reason: 'Theme change should affect Library background color');

      // Verify the Scaffold has the correct background color
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(scaffold.backgroundColor, equals(ReadingThemes.draculaDark().surface),
          reason: 'Library Scaffold should explicitly use theme surface color');
    });

    testWidgets('Selecting Solarized Light theme changes Library to light background', 
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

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

      // Verify we're back on Library
      expect(find.text('Library'), findsOneWidget);

      // Get the theme
      final context = tester.element(find.text('Library'));
      final theme = Theme.of(context);

      // Verify the surface color is Solarized Light's cream color
      expect(theme.colorScheme.surface, 
          equals(ReadingThemes.solarizedLight().surface),
          reason: 'Library background should use Solarized Light theme surface color');

      // Verify it's a light color (high luminance)
      final surface = theme.colorScheme.surface;
      final r = (surface.r * 255.0).round().clamp(0, 255);
      final g = (surface.g * 255.0).round().clamp(0, 255);
      final b = (surface.b * 255.0).round().clamp(0, 255);
      final luminance = (r * 0.299 + g * 0.587 + b * 0.114);
      
      expect(luminance, greaterThan(128),
          reason: 'Solarized Light should have a bright Library background');
    });

    testWidgets('Library empty state uses theme colors', 
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // The library should be empty on first launch
      expect(find.text('Your library is empty'), findsOneWidget);

      // Find the empty state icon
      final emptyIcon = find.byIcon(Icons.menu_book);
      expect(emptyIcon, findsWidgets);

      // Get the icon widget and verify it uses theme color
      final iconWidget = tester.widget<Icon>(emptyIcon.first);
      final context = tester.element(find.text('Library'));
      final theme = Theme.of(context);

      expect(iconWidget.color, equals(theme.colorScheme.onSurfaceVariant),
          reason: 'Empty state icon should use theme onSurfaceVariant color');
    });
  });
}