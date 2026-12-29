import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:monoword/main.dart' as app;
import 'package:monoword/app/theme/reading_themes.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Select Dracula theme and verify it works', (WidgetTester tester) async {
    app.main();
    await tester.pumpAndSettle(const Duration(seconds: 3));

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

    // Now verify Dracula colors are applied
    final context = tester.element(find.text('Library'));
    final currentTheme = Theme.of(context);
    final dracula = ReadingThemes.draculaDark();

    print('\n=== AFTER SELECTING DRACULA ===');
    print('Background matches Dracula: ${currentTheme.colorScheme.surface == dracula.surface}');
    print('Primary (purple) matches: ${currentTheme.colorScheme.primary == dracula.primary}');
    
    // Check gear icon
    final gearIcon = tester.widget<Icon>(find.byIcon(Icons.settings));
    print('Gear icon uses onSurface: ${gearIcon.color == dracula.onSurface}');
    
    // Check FAB
    final fabIcon = find.descendant(
      of: find.byType(FloatingActionButton),
      matching: find.byIcon(Icons.add),
    );
    if (fabIcon.evaluate().isNotEmpty) {
      final iconWidget = tester.widget<Icon>(fabIcon);
      print('FAB icon uses onPrimaryContainer: ${iconWidget.color == dracula.onPrimaryContainer}');
    }

    // Verify the theme is now Dracula
    expect(
      currentTheme.colorScheme.surface,
      equals(dracula.surface),
      reason: 'After selecting Dracula, background should match',
    );
    
    expect(
      currentTheme.colorScheme.primary,
      equals(dracula.primary),
      reason: 'After selecting Dracula, primary color should be purple',
    );
  });
}