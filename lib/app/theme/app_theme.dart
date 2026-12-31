import 'package:material_ui/material_ui.dart';

import 'color_schemes.dart';
import 'reading_themes.dart';
import 'typography.dart' as app_typography;

/// The themes a user can choose from.
abstract final class AppTheme {
  /// Build a theme with common styling applied to the given color scheme.
  static ThemeData _buildTheme(ColorScheme colorScheme) {
    final textTheme = app_typography.Typography.textTheme();
    final isDark = colorScheme.brightness == Brightness.dark;

    return ThemeData(
      useMaterial3: true,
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

  /// The color schemes on offer, by the name shown in the settings.
  static final Map<String, ColorScheme> _schemes = {
    'Catppuccin Latte': ReadingThemes.catppuccinLatte(),
    'Catppuccin Mocha': ReadingThemes.catppuccinMocha(),
    'Dark': ColorSchemes.dark(),
    'Dracula': ReadingThemes.draculaDark(),
    'Gruvbox Dark': ReadingThemes.gruvboxDark(),
    'Gruvbox Light': ReadingThemes.gruvboxLight(),
    'Light': ColorSchemes.light(),
    'Nord': ReadingThemes.nordDark(),
    'Rosé Pine Dawn': ReadingThemes.rosePineDawn(),
    'Rosé Pine Main': ReadingThemes.rosePineMain(),
    'Solarized Dark': ReadingThemes.solarizedDark(),
    'Solarized Light': ReadingThemes.solarizedLight(),
    'Tokyo Night': ReadingThemes.tokyoNightDark(),
  };

  /// Follows the device: [_schemes] "Light" by day and "Dark" by night.
  static const system = 'System';

  /// Every choice for the theme setting.
  static List<String> get names => [system, ..._schemes.keys];

  /// The theme called [name] for a device in [brightness] mode.
  ///
  /// Only [system], also used for unknown names, depends on the brightness.
  static ThemeData named(String name, Brightness brightness) => _buildTheme(
        _schemes[name] ??
            _schemes[brightness == Brightness.light ? 'Light' : 'Dark']!,
      );
}
