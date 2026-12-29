import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:monoword/main.dart' as app;
import 'package:monoword/app/theme/reading_themes.dart';

/// Test that explicitly selects Dracula theme and verifies it's applied
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Select Dracula theme and verify it is applied', 
      (WidgetTester tester) async {
    app.main();
    await tester.pumpAndSettle(const Duration(seconds: 3));

    print('\n=== BEFORE THEME SELECTION ===');
    var context = tester.element(find.text('Library'));
    var currentTheme = Theme.of(context);
    print('Current surface: ${currentTheme.colorScheme.surface}');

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
    print('\n=== SELECTING DRACULA THEME ===');
    await tester.tap(find.text('Dracula').last);
    await tester.pumpAndSettle(const Duration(milliseconds: 500));

    // Navigate back to Library
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle(const Duration(milliseconds: 500));

    print('\n=== AFTER THEME SELECTION ===');
    context = tester.element(find.text('Library'));
    currentTheme = Theme.of(context);
    
    final dracula = ReadingThemes.draculaDark();
    
    print('Current surface: ${currentTheme.colorScheme.surface}');
    print('Expected Dracula surface: ${dracula.surface}');
    print('Match: ${currentTheme.colorScheme.surface == dracula.surface ? "✅ YES" : "❌ NO"}');
    
    print('\nCurrent onSurface: ${currentTheme.colorScheme.onSurface}');
    print('Expected Dracula onSurface: ${dracula.onSurface}');
    print('Match: ${currentTheme.colorScheme.onSurface == dracula.onSurface ? "✅ YES" : "❌ NO"}');

    // Check if the theme actually changed
    expect(
      currentTheme.colorScheme.surface,
      equals(dracula.surface),
      reason: 'After selecting Dracula, the surface color should match Dracula',
    );
  });
}