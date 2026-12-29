import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:monoword/app/theme/reading_themes.dart';

/// Tests that verify themes actually change concrete widget colors.
/// These tests assert specific color values, not just that the app doesn't crash.
void main() {
  group('Theme Color Verification - Concrete Assertions', () {
    testWidgets('Dracula theme has correct surface color', 
        (WidgetTester tester) async {
      final draculaColors = ReadingThemes.draculaDark();
      
      // Verify Dracula's surface color is the expected dark blue-gray
      expect(draculaColors.surface, equals(const Color(0xFF282A36)));
      expect(draculaColors.onSurface, equals(const Color(0xFFF8F8F2)));
      expect(draculaColors.primary, equals(const Color(0xFFBD93F9)));
    });

    testWidgets('Solarized Light theme has correct surface color', 
        (WidgetTester tester) async {
      final solarizedColors = ReadingThemes.solarizedLight();
      
      // Verify Solarized Light's surface color is the expected cream
      expect(solarizedColors.surface, equals(const Color(0xFFFDF6E3)));
      expect(solarizedColors.onSurface, equals(const Color(0xFF657B83)));
      expect(solarizedColors.primary, equals(const Color(0xFF268BD2)));
    });

    testWidgets('Catppuccin Mocha theme has correct colors', 
        (WidgetTester tester) async {
      final mochaColors = ReadingThemes.catppuccinMocha();
      
      // Verify Catppuccin Mocha's colors
      expect(mochaColors.surface, equals(const Color(0xFF1E1E2E)));
      expect(mochaColors.onSurface, equals(const Color(0xFFCDD6F4)));
      expect(mochaColors.primary, equals(const Color(0xFF89B4FA)));
    });

    testWidgets('Nord theme has correct colors', 
        (WidgetTester tester) async {
      final nordColors = ReadingThemes.nordDark();
      
      // Verify Nord's colors
      expect(nordColors.surface, equals(const Color(0xFF2E3440)));
      expect(nordColors.onSurface, equals(const Color(0xFFD8DEE9)));
      expect(nordColors.primary, equals(const Color(0xFF88C0D0)));
    });

    testWidgets('All themes have distinct surface colors', 
        (WidgetTester tester) async {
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

      // Verify all surface colors are unique
      final surfaceColors = themes.map((t) => t.surface).toSet();
      expect(surfaceColors.length, equals(themes.length), 
          reason: 'All themes should have unique surface colors');

      // Verify all onSurface colors are unique
      final onSurfaceColors = themes.map((t) => t.onSurface).toSet();
      expect(onSurfaceColors.length, equals(themes.length),
          reason: 'All themes should have unique onSurface colors');
    });

    testWidgets('Theme surface and onSurface colors are different (readability)', 
        (WidgetTester tester) async {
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

    testWidgets('Light themes have light surfaces, dark themes have dark surfaces', 
        (WidgetTester tester) async {
      // Light themes should have bright surfaces (high luminance)
      final lightThemes = [
        ReadingThemes.solarizedLight(),
        ReadingThemes.catppuccinLatte(),
        ReadingThemes.gruvboxLight(),
        ReadingThemes.rosePineDawn(),
      ];

      for (final theme in lightThemes) {
        // Calculate relative luminance (simplified)
        final surface = theme.surface;
        final r = (surface.r * 255.0).round().clamp(0, 255);
        final g = (surface.g * 255.0).round().clamp(0, 255);
        final b = (surface.b * 255.0).round().clamp(0, 255);
        final luminance = (r * 0.299 + g * 0.587 + b * 0.114);
        expect(luminance, greaterThan(128),
            reason: 'Light theme surfaces should be bright (luminance > 128)');
      }

      // Dark themes should have dark surfaces (low luminance)
      final darkThemes = [
        ReadingThemes.solarizedDark(),
        ReadingThemes.catppuccinMocha(),
        ReadingThemes.nordDark(),
        ReadingThemes.draculaDark(),
        ReadingThemes.tokyoNightDark(),
        ReadingThemes.gruvboxDark(),
        ReadingThemes.rosePineMain(),
      ];

      for (final theme in darkThemes) {
        final surface = theme.surface;
        final r = (surface.r * 255.0).round().clamp(0, 255);
        final g = (surface.g * 255.0).round().clamp(0, 255);
        final b = (surface.b * 255.0).round().clamp(0, 255);
        final luminance = (r * 0.299 + g * 0.587 + b * 0.114);
        expect(luminance, lessThan(128),
            reason: 'Dark theme surfaces should be dark (luminance < 128)');
      }
    });
  });
}