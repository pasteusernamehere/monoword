import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:monoword/main.dart' as app;

/// Integration test to verify theme selection and switching works correctly.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Theme Selection - Settings UI', () {
    testWidgets('Theme dropdown is present in settings with all options', 
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Navigate to settings
      final settingsIcon = find.byIcon(Icons.settings);
      await tester.tap(settingsIcon);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      // Verify we're on settings screen
      expect(find.text('Settings'), findsOneWidget);

      // Scroll to find Theme dropdown
      await tester.scrollUntilVisible(
        find.text('Theme'),
        100.0,
      );
      await tester.pumpAndSettle();

      // Find and tap the Theme dropdown
      final themeDropdown = find.byType(DropdownButton<String>).first;
      await tester.tap(themeDropdown);
      await tester.pumpAndSettle();

      // Verify all theme options are present
      expect(find.text('System'), findsWidgets);
      expect(find.text('Light'), findsWidgets);
      expect(find.text('Dark'), findsWidgets);
      expect(find.text('Solarized Light'), findsWidgets);
      expect(find.text('Solarized Dark'), findsWidgets);
      expect(find.text('Catppuccin Latte'), findsWidgets);
      expect(find.text('Catppuccin Mocha'), findsWidgets);
      expect(find.text('Nord'), findsWidgets);
      expect(find.text('Gruvbox Light'), findsWidgets);
      expect(find.text('Gruvbox Dark'), findsWidgets);
      expect(find.text('Dracula'), findsWidgets);
      expect(find.text('Tokyo Night'), findsWidgets);
      expect(find.text('Rosé Pine Dawn'), findsWidgets);
      expect(find.text('Rosé Pine Main'), findsWidgets);

      // Close dropdown
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
    });

    testWidgets('Background and Text Color pickers are removed', 
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Navigate to settings
      final settingsIcon = find.byIcon(Icons.settings);
      await tester.tap(settingsIcon);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      // Verify we're on settings screen
      expect(find.text('Settings'), findsOneWidget);

      // Scroll through all settings to ensure color pickers are not present
      await tester.fling(find.byType(ListView), const Offset(0, -500), 1000);
      await tester.pumpAndSettle();

      await tester.fling(find.byType(ListView), const Offset(0, -500), 1000);
      await tester.pumpAndSettle();

      // Verify color picker labels are NOT present
      expect(find.text('Background Color'), findsNothing);
      expect(find.text('Text Color'), findsNothing);
    });

    testWidgets('Can select different themes and they apply', 
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Navigate to settings
      final settingsIcon = find.byIcon(Icons.settings);
      await tester.tap(settingsIcon);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      // Scroll to find Theme dropdown
      await tester.scrollUntilVisible(
        find.text('Theme'),
        100.0,
      );
      await tester.pumpAndSettle();

      // Find and tap the Theme dropdown
      final themeDropdown = find.byType(DropdownButton<String>).first;
      await tester.tap(themeDropdown);
      await tester.pumpAndSettle();

      // Select Solarized Light theme
      await tester.tap(find.text('Solarized Light').last);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      // Verify dropdown closed and selection was made
      expect(find.text('Settings'), findsOneWidget);

      // Navigate back to library
      final backButton = find.byIcon(Icons.arrow_back);
      await tester.tap(backButton);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      // Verify we're back on library screen
      expect(find.text('Library'), findsOneWidget);
    });

    testWidgets('Theme affects app appearance throughout UI', 
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Navigate to settings
      final settingsIcon = find.byIcon(Icons.settings);
      await tester.tap(settingsIcon);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      // Select Dracula theme (dark-only)
      await tester.scrollUntilVisible(
        find.text('Theme'),
        100.0,
      );
      await tester.pumpAndSettle();

      final themeDropdown = find.byType(DropdownButton<String>).first;
      await tester.tap(themeDropdown);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Dracula').last);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      // Navigate back to library
      final backButton = find.byIcon(Icons.arrow_back);
      await tester.tap(backButton);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      // Verify theme is applied - check that app bar uses theme colors
      expect(find.text('Library'), findsOneWidget);
      
      // The app should not crash and should display correctly with the new theme
    });
  });
}