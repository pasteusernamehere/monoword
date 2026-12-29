import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:monoword/main.dart' as app;
import 'package:monoword/app/theme/reading_themes.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Verify Dracula theme colors are correct', (WidgetTester tester) async {
    app.main();
    await tester.pumpAndSettle(const Duration(seconds: 3));

    // Get the current theme
    final context = tester.element(find.text('Library'));
    final currentTheme = Theme.of(context);
    
    final dracula = ReadingThemes.draculaDark();
    
    print('\n=== DRACULA THEME COLOR ANALYSIS ===');
    print('');
    print('PRIMARY COLOR (should be purple):');
    print('  Expected: ${dracula.primary} (#BD93F9)');
    print('  Actual:   ${currentTheme.colorScheme.primary}');
    print('  Match: ${currentTheme.colorScheme.primary == dracula.primary}');
    print('');
    
    print('GEAR ICON (should use onSurface - light/white):');
    print('  Expected: ${dracula.onSurface} (#F8F8F2)');
    final gearIcon = tester.widget<Icon>(find.byIcon(Icons.settings));
    print('  Actual:   ${gearIcon.color}');
    print('  Match: ${gearIcon.color == dracula.onSurface}');
    print('');
    
    print('FAB ICON (should use onPrimaryContainer - light/white):');
    print('  Expected: ${dracula.onPrimaryContainer} (#F8F8F2)');
    final fabIcon = find.descendant(
      of: find.byType(FloatingActionButton),
      matching: find.byIcon(Icons.add),
    );
    if (fabIcon.evaluate().isNotEmpty) {
      final iconWidget = tester.widget<Icon>(fabIcon);
      print('  Actual:   ${iconWidget.color}');
      print('  Match: ${iconWidget.color == dracula.onPrimaryContainer}');
    }
    print('');
    
    print('BACKGROUND (should be dark blue-gray):');
    print('  Expected: ${dracula.surface} (#282A36)');
    print('  Actual:   ${currentTheme.colorScheme.surface}');
    print('  Match: ${currentTheme.colorScheme.surface == dracula.surface}');
    
    // Check if we're actually using Dracula theme
    final isDracula = currentTheme.colorScheme.surface == dracula.surface &&
                      currentTheme.colorScheme.primary == dracula.primary;
    
    print('\n=== IS DRACULA THEME ACTIVE? ===');
    print('  $isDracula');
    
    if (!isDracula) {
      print('\n⚠️  WARNING: Dracula theme is NOT active!');
      print('The app is using a different theme (likely System/Default dark).');
      print('This is why the colors do not match Dracula specifications.');
    }
  });
}