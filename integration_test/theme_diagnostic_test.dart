import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:monoword/main.dart' as app;
import 'package:monoword/app/theme/reading_themes.dart';

/// Quick diagnostic test to check what theme is actually applied on the emulator
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Check current theme colors on Library page', 
      (WidgetTester tester) async {
    app.main();
    await tester.pumpAndSettle(const Duration(seconds: 3));

    // Get the current theme from the context
    final context = tester.element(find.text('Library'));
    final currentTheme = Theme.of(context);

    print('\n=== CURRENT THEME DIAGNOSTIC ===');
    print('Surface color: ${currentTheme.colorScheme.surface}');
    print('OnSurface color: ${currentTheme.colorScheme.onSurface}');
    print('Primary color: ${currentTheme.colorScheme.primary}');
    print('PrimaryContainer color: ${currentTheme.colorScheme.primaryContainer}');
    print('OnPrimaryContainer color: ${currentTheme.colorScheme.onPrimaryContainer}');

    // Check if it matches Dracula
    final dracula = ReadingThemes.draculaDark();
    print('\n=== DRACULA THEME (EXPECTED) ===');
    print('Surface: ${dracula.surface}');
    print('OnSurface: ${dracula.onSurface}');
    print('Primary: ${dracula.primary}');
    print('PrimaryContainer: ${dracula.primaryContainer}');
    print('OnPrimaryContainer: ${dracula.onPrimaryContainer}');

    // Check if it matches any known theme
    final themes = {
      'Dracula': ReadingThemes.draculaDark(),
      'Solarized Light': ReadingThemes.solarizedLight(),
      'Solarized Dark': ReadingThemes.solarizedDark(),
      'Nord': ReadingThemes.nordDark(),
      'Catppuccin Mocha': ReadingThemes.catppuccinMocha(),
      'Tokyo Night': ReadingThemes.tokyoNightDark(),
    };

    print('\n=== MATCHING AGAINST KNOWN THEMES ===');
    for (final entry in themes.entries) {
      final matches = currentTheme.colorScheme.surface == entry.value.surface;
      print('${entry.key}: ${matches ? "✅ MATCH" : "❌ No match"}');
    }

    // Now check the actual widget colors
    print('\n=== ACTUAL WIDGET COLORS ===');
    
    // Check Library title
    final titleWidget = tester.widget<Text>(find.text('Library'));
    print('Library title color: ${titleWidget.style?.color}');
    
    // Check settings icon
    final settingsIcon = tester.widget<Icon>(find.byIcon(Icons.settings));
    print('Settings icon color: ${settingsIcon.color}');
    
    // Check FAB
    final fabFinder = find.byType(FloatingActionButton);
    if (fabFinder.evaluate().isNotEmpty) {
      final fab = tester.widget<FloatingActionButton>(fabFinder.first);
      print('FAB background color: ${fab.backgroundColor}');
      print('FAB foreground color: ${fab.foregroundColor}');
    }

    print('\n=== END DIAGNOSTIC ===\n');
  });
}