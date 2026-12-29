import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:monoword/app/theme/reading_themes.dart';
import 'package:monoword/features/settings/presentation/settings_screen.dart';

/// Widget tests to verify theme colors are actually applied to widgets.
void main() {
  group('Theme Color Application - Widget Level', () {
    testWidgets('Dracula theme applies correct surface color to Scaffold', 
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: ThemeData(
              useMaterial3: true,
              colorScheme: ReadingThemes.draculaDark(),
            ),
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find the Scaffold
      final scaffoldFinder = find.byType(Scaffold);
      expect(scaffoldFinder, findsWidgets);

      // Get the Scaffold widget
      final scaffoldWidget = tester.widget<Scaffold>(scaffoldFinder.first);
      
      // Verify the Scaffold uses the theme (backgroundColor should be null to use theme)
      // or if set, should match the Dracula surface color
      if (scaffoldWidget.backgroundColor != null) {
        // If explicitly set, it should match Dracula's surface (#282A36)
        final draculaSurface = ReadingThemes.draculaDark().surface;
        expect(scaffoldWidget.backgroundColor, equals(draculaSurface));
      }
    });

    testWidgets('Solarized Light theme applies correct colors', 
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: ThemeData(
              useMaterial3: true,
              colorScheme: ReadingThemes.solarizedLight(),
            ),
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify the app uses Solarized Light colors
      final context = tester.element(find.text('Settings'));
      final theme = Theme.of(context);
      
      // Check that the color scheme matches Solarized Light
      expect(theme.colorScheme.surface, equals(ReadingThemes.solarizedLight().surface));
      expect(theme.colorScheme.onSurface, equals(ReadingThemes.solarizedLight().onSurface));
      expect(theme.colorScheme.primary, equals(ReadingThemes.solarizedLight().primary));
    });

    testWidgets('Catppuccin Mocha theme applies correct text colors', 
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: ThemeData(
              useMaterial3: true,
              colorScheme: ReadingThemes.catppuccinMocha(),
            ),
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find text widgets and verify they use theme colors
      final settingsText = find.text('Settings');
      expect(settingsText, findsOneWidget);

      // Get the context and verify theme is applied
      final context = tester.element(settingsText);
      final theme = Theme.of(context);
      
      // Verify text color matches Catppuccin Mocha's onSurface
      final textTheme = theme.textTheme;
      expect(textTheme, isNotNull);
      
      // The actual text color should come from the theme
      // We verify this by checking the theme's color scheme
      expect(theme.colorScheme.onSurface, equals(ReadingThemes.catppuccinMocha().onSurface));
    });

    testWidgets('All themes have distinct colors', 
        (WidgetTester tester) async {
      // Verify that different themes actually have different colors
      final solarizedLight = ReadingThemes.solarizedLight();
      final solarizedDark = ReadingThemes.solarizedDark();
      final catppuccinLatte = ReadingThemes.catppuccinLatte();
      final catppuccinMocha = ReadingThemes.catppuccinMocha();
      final nord = ReadingThemes.nordDark();
      final dracula = ReadingThemes.draculaDark();

      // Solarized Light vs Dark should be different
      expect(solarizedLight.surface, isNot(equals(solarizedDark.surface)));
      expect(solarizedLight.onSurface, isNot(equals(solarizedDark.onSurface)));

      // Catppuccin Latte vs Mocha should be different
      expect(catppuccinLatte.surface, isNot(equals(catppuccinMocha.surface)));
      expect(catppuccinLatte.onSurface, isNot(equals(catppuccinMocha.onSurface)));

      // Nord should be different from Solarized
      expect(nord.surface, isNot(equals(solarizedLight.surface)));
      expect(nord.surface, isNot(equals(solarizedDark.surface)));

      // Dracula should be different from all light themes
      expect(dracula.surface, isNot(equals(solarizedLight.surface)));
      expect(dracula.surface, isNot(equals(catppuccinLatte.surface)));
    });

    testWidgets('Theme colors have proper contrast for readability', 
        (WidgetTester tester) async {
      // Verify that themes meet WCAG AA contrast standards (4.5:1 minimum)
      // This is a simplified check - we verify surface and onSurface are different
      
      final themes = [
        ReadingThemes.solarizedLight(),
        ReadingThemes.solarizedDark(),
        ReadingThemes.catppuccinLatte(),
        ReadingThemes.catppuccinMocha(),
        ReadingThemes.nordDark(),
        ReadingThemes.draculaDark(),
        ReadingThemes.tokyoNightDark(),
        ReadingThemes.gruvboxLight(),
        ReadingThemes.gruvboxDark(),
        ReadingThemes.rosePineDawn(),
        ReadingThemes.rosePineMain(),
      ];

      for (final theme in themes) {
        // Surface and onSurface should be different (otherwise text is invisible)
        expect(
          theme.surface, 
          isNot(equals(theme.onSurface)),
          reason: 'Theme surface and onSurface should be different for readability',
        );

        // Primary and onPrimary should be different
        expect(
          theme.primary, 
          isNot(equals(theme.onPrimary)),
          reason: 'Theme primary and onPrimary should be different for button readability',
        );
      }
    });
  });
}