import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:monoword/main.dart' as app;

/// Integration test to verify theme selection and switching works correctly.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Theme Selection - Settings UI', () {
    testWidgets('Theme Family dropdown is present in settings', 
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Navigate to settings
      final settingsIcon = find.byIcon(Icons.settings);
      await tester.tap(settingsIcon);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      // Verify we're on settings screen
      expect(find.text('Settings'), findsOneWidget);

      // Scroll to find Theme Family dropdown
      await tester.scrollUntilVisible(
        find.text('Theme Family'),
        100.0,
      );
      await tester.pumpAndSettle();

      // Verify Theme Family dropdown exists
      expect(find.text('Theme Family'), findsOneWidget);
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

    testWidgets('Theme Family dropdown contains all theme options', 
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Navigate to settings
      final settingsIcon = find.byIcon(Icons.settings);
      await tester.tap(settingsIcon);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      // Scroll to find Theme Family dropdown
      await tester.scrollUntilVisible(
        find.text('Theme Family'),
        100.0,
      );
      await tester.pumpAndSettle();

      // Find and tap the Theme Family dropdown
      final themeFamilyDropdown = find.byType(DropdownButton<String>).first;
      await tester.tap(themeFamilyDropdown);
      await tester.pumpAndSettle();

      // Verify all theme options are present
      expect(find.text('Default'), findsWidgets);
      expect(find.text('Solarized'), findsWidgets);
      expect(find.text('Catppuccin'), findsWidgets);
      expect(find.text('Nord'), findsWidgets);
      expect(find.text('Gruvbox'), findsWidgets);
      expect(find.text('Dracula'), findsWidgets);
      expect(find.text('Tokyo Night'), findsWidgets);
      expect(find.text('Rosé Pine'), findsWidgets);

      // Close dropdown
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
    });

    testWidgets('Can select different theme families', 
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Navigate to settings
      final settingsIcon = find.byIcon(Icons.settings);
      await tester.tap(settingsIcon);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      // Scroll to find Theme Family dropdown
      await tester.scrollUntilVisible(
        find.text('Theme Family'),
        100.0,
      );
      await tester.pumpAndSettle();

      // Find and tap the Theme Family dropdown
      final themeFamilyDropdown = find.byType(DropdownButton<String>).first;
      await tester.tap(themeFamilyDropdown);
      await tester.pumpAndSettle();

      // Select Solarized theme
      await tester.tap(find.text('Solarized').last);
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
  });
}