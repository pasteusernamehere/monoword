import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:monoword/main.dart' as app;
import 'package:monoword/app/theme/reading_themes.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Show actual theme colors being used', (WidgetTester tester) async {
    app.main();
    await tester.pumpAndSettle(const Duration(seconds: 3));

    // Get the current theme
    final context = tester.element(find.text('Library'));
    final currentTheme = Theme.of(context);
    
    print('\n=== CURRENT THEME IN USE ===');
    print('Surface (background): ${currentTheme.colorScheme.surface}');
    print('OnSurface (main text): ${currentTheme.colorScheme.onSurface}');
    print('OnSurfaceVariant (muted text/icons): ${currentTheme.colorScheme.onSurfaceVariant}');
    print('Primary: ${currentTheme.colorScheme.primary}');
    
    final dracula = ReadingThemes.draculaDark();
    print('\n=== EXPECTED DRACULA COLORS ===');
    print('Surface: ${dracula.surface}');
    print('OnSurface: ${dracula.onSurface}');
    print('OnSurfaceVariant: ${dracula.onSurfaceVariant}');
    print('Primary: ${dracula.primary}');
    
    print('\n=== MATCH CHECK ===');
    print('Surface matches: ${currentTheme.colorScheme.surface == dracula.surface}');
    print('OnSurface matches: ${currentTheme.colorScheme.onSurface == dracula.onSurface}');
    print('OnSurfaceVariant matches: ${currentTheme.colorScheme.onSurfaceVariant == dracula.onSurfaceVariant}');
    
    // Check the empty state icon
    final emptyIcon = find.byIcon(Icons.menu_book);
    if (emptyIcon.evaluate().isNotEmpty) {
      final iconWidget = tester.widget<Icon>(emptyIcon.first);
      print('\n=== EMPTY STATE ICON ===');
      print('Actual icon color: ${iconWidget.color}');
      print('Expected (onSurfaceVariant): ${dracula.onSurfaceVariant}');
      print('Matches: ${iconWidget.color == dracula.onSurfaceVariant}');
    }
  });
}