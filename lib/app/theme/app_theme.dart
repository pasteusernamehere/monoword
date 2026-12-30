import 'package:material_ui/material_ui.dart';

import 'color_schemes.dart';
import 'reading_themes.dart';
import 'typography.dart' as app_typography;

/// Centralized theme configuration for the RSVP Reader application.
///
/// Provides light and dark themes with Material 3 design system,
/// customized for an optimal reading experience.
class AppTheme {
  /// Build a theme with common styling applied to the given color scheme.
  static ThemeData _buildTheme(ColorScheme colorScheme, Brightness brightness) {
    final textTheme = app_typography.Typography.textTheme();
    final isDark = brightness == Brightness.dark;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      textTheme: textTheme,

      // App bar styling
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        centerTitle: false,
      ),

      // Card styling with subtle elevation
      cardTheme: CardThemeData(
        elevation: isDark ? 2 : 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),

      // Button styling
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),

      // Floating action button
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        elevation: isDark ? 3 : 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),

      // Input decoration for forms
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
      ),
    );
  }

  /// Light theme optimized for daytime reading
  static ThemeData light() => _buildTheme(ColorSchemes.light(), Brightness.light);

  /// Dark theme optimized for extended reading sessions
  static ThemeData dark() => _buildTheme(ColorSchemes.dark(), Brightness.dark);

  /// Solarized Light theme
  static ThemeData solarizedLight() => _buildTheme(ReadingThemes.solarizedLight(), Brightness.light);

  /// Solarized Dark theme
  static ThemeData solarizedDark() => _buildTheme(ReadingThemes.solarizedDark(), Brightness.dark);

  /// Catppuccin Latte (light) theme
  static ThemeData catppuccinLatte() => _buildTheme(ReadingThemes.catppuccinLatte(), Brightness.light);

  /// Catppuccin Mocha (dark) theme
  static ThemeData catppuccinMocha() => _buildTheme(ReadingThemes.catppuccinMocha(), Brightness.dark);

  /// Nord Dark theme
  static ThemeData nordDark() => _buildTheme(ReadingThemes.nordDark(), Brightness.dark);

  /// Gruvbox Light theme
  static ThemeData gruvboxLight() => _buildTheme(ReadingThemes.gruvboxLight(), Brightness.light);

  /// Gruvbox Dark theme
  static ThemeData gruvboxDark() => _buildTheme(ReadingThemes.gruvboxDark(), Brightness.dark);

  /// Dracula Dark theme
  static ThemeData draculaDark() => _buildTheme(ReadingThemes.draculaDark(), Brightness.dark);

  /// Tokyo Night Dark theme
  static ThemeData tokyoNightDark() => _buildTheme(ReadingThemes.tokyoNightDark(), Brightness.dark);

  /// Rosé Pine Dawn (light) theme
  static ThemeData rosePineDawn() => _buildTheme(ReadingThemes.rosePineDawn(), Brightness.light);

  /// Rosé Pine Main (dark) theme
  static ThemeData rosePineMain() => _buildTheme(ReadingThemes.rosePineMain(), Brightness.dark);
}
