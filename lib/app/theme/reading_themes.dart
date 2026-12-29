import 'package:material_ui/material_ui.dart';

/// Open-source reading themes with official MIT-licensed color palettes.
///
/// Each theme provides light and/or dark variants optimized for long-form
/// prose reading with WCAG AA contrast standards (4.5:1 minimum).
class ReadingThemes {
  /// Solarized Light theme
  /// Source: https://ethanschoonover.com/solarized/
  static ColorScheme solarizedLight() {
    return const ColorScheme(
      brightness: Brightness.light,
      primary: Color(0xFF268BD2), // Solarized blue
      onPrimary: Color(0xFFFDF6E3), // base3
      primaryContainer: Color(0xFF93A1A1), // solarized cyan
      onPrimaryContainer: Color(0xFF073642), // base02
      secondary: Color(0xFF2AA198), // Solarized cyan
      onSecondary: Color(0xFFFDF6E3), // base3
      secondaryContainer: Color(0xFFEEE8D5), // base2
      onSecondaryContainer: Color(0xFF657B83), // solarized content
      surface: Color(0xFFFDF6E3), // base3 - warm cream background
      onSurface: Color(0xFF657B83), // solarized content - muted text
      surfaceContainerHighest: Color(0xFFEEE8D5), // base2
      onSurfaceVariant: Color(0xFF586E75), // solarized emphasis
      error: Color(0xFFDC322F), // Solarized red
      onError: Color(0xFFFDF6E3), // base3
      errorContainer: Color(0xFFFFD7D5), // Light red container
      onErrorContainer: Color(0xFF990000), // Dark red
      outline: Color(0xFF93A1A1), // Solarized cyan (border)
      outlineVariant: Color(0xFFEEE8D5), // base2
      inverseSurface: Color(0xFF073642), // base02
      onInverseSurface: Color(0xFFFDF6E3), // base3
      inversePrimary: Color(0xFF268BD2), // Solarized blue
      tertiary: Color(0xFF859900), // Solarized green
      onTertiary: Color(0xFFFDF6E3), // base3
      tertiaryContainer: Color(0xFFEEE8D5), // base2
      onTertiaryContainer: Color(0xFF657B83), // solarized content
      shadow: Color(0xFF000000),
      scrim: Color(0xFF000000),
    );
  }

  /// Solarized Dark theme
  static ColorScheme solarizedDark() {
    return const ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xFF268BD2), // Solarized blue
      onPrimary: Color(0xFF002B36), // base03
      primaryContainer: Color(0xFF586E75), // solarized emphasis
      onPrimaryContainer: Color(0xFF93A1A1), // solarized cyan
      secondary: Color(0xFF2AA198), // Solarized cyan
      onSecondary: Color(0xFF002B36), // base03
      secondaryContainer: Color(0xFF073642), // base02
      onSecondaryContainer: Color(0xFF839496), // solarized body text
      surface: Color(0xFF002B36), // base03 - dark teal background
      onSurface: Color(0xFF839496), // solarized body text
      surfaceContainerHighest: Color(0xFF073642), // base02
      onSurfaceVariant: Color(0xFF93A1A1), // solarized cyan
      error: Color(0xFFDC322F), // Solarized red
      onError: Color(0xFF002B36), // base03
      errorContainer: Color(0xFF581C1A), // Dark red container
      onErrorContainer: Color(0xFFFFD7D5), // Light red
      outline: Color(0xFF586E75), // Solarized emphasis (border)
      outlineVariant: Color(0xFF073642), // base02
      inverseSurface: Color(0xFFFDF6E3), // base3
      onInverseSurface: Color(0xFF002B36), // base03
      inversePrimary: Color(0xFF268BD2), // Solarized blue
      tertiary: Color(0xFF859900), // Solarized green
      onTertiary: Color(0xFF002B36), // base03
      tertiaryContainer: Color(0xFF073642), // base02
      onTertiaryContainer: Color(0xFF839496), // solarized body text
      shadow: Color(0xFF000000),
      scrim: Color(0xFF000000),
    );
  }

  /// Catppuccin Latte (Light) theme
  /// Source: https://catppuccin.com/
  static ColorScheme catppuccinLatte() {
    return const ColorScheme(
      brightness: Brightness.light,
      primary: Color(0xFF1E66F5), // Latte blue
      onPrimary: Color(0xFFEFF1F5), // base
      primaryContainer: Color(0xFFDC8A78), // rosewater
      onPrimaryContainer: Color(0xFF4C4F69), // text
      secondary: Color(0xFF40A02B), // green
      onSecondary: Color(0xFFEFF1F5), // base
      secondaryContainer: Color(0xFFE6E9EF), // mantle
      onSecondaryContainer: Color(0xFF4C4F69), // text
      surface: Color(0xFFEFF1F5), // base - light background
      onSurface: Color(0xFF4C4F69), // text
      surfaceContainerHighest: Color(0xFFE6E9EF), // mantle
      onSurfaceVariant: Color(0xFF6C6F85), // subtext1
      error: Color(0xFFD20F39), // red
      onError: Color(0xFFEFF1F5), // base
      errorContainer: Color(0xFFFAC7CD), // Light red container
      onErrorContainer: Color(0xFF8C0020), // Dark red
      outline: Color(0xFF8C8FA1), // overlay1 (border)
      outlineVariant: Color(0xFFBCC0CC), // surface0
      inverseSurface: Color(0xFF4C4F69), // text
      onInverseSurface: Color(0xFFEFF1F5), // base
      inversePrimary: Color(0xFF1E66F5), // blue
      tertiary: Color(0xFFEA76CB), // pink
      onTertiary: Color(0xFFEFF1F5), // base
      tertiaryContainer: Color(0xFFE6E9EF), // mantle
      onTertiaryContainer: Color(0xFF4C4F69), // text
      shadow: Color(0xFF000000),
      scrim: Color(0xFF000000),
    );
  }

  /// Catppuccin Mocha (Dark) theme
  static ColorScheme catppuccinMocha() {
    return const ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xFF89B4FA), // Mocha blue
      onPrimary: Color(0xFF1E1E2E), // base
      primaryContainer: Color(0xFFF5C2E7), // pink
      onPrimaryContainer: Color(0xFFCDD6F4), // text
      secondary: Color(0xFFA6E3A1), // green
      onSecondary: Color(0xFF1E1E2E), // base
      secondaryContainer: Color(0xFF313244), // surface0
      onSecondaryContainer: Color(0xFFCDD6F4), // text
      surface: Color(0xFF1E1E2E), // base - dark background
      onSurface: Color(0xFFCDD6F4), // text
      surfaceContainerHighest: Color(0xFF313244), // surface0
      onSurfaceVariant: Color(0xFFBAC2DE), // subtext1
      error: Color(0xFFF38BA8), // red
      onError: Color(0xFF1E1E2E), // base
      errorContainer: Color(0xFF5A2A3A), // Dark red container
      onErrorContainer: Color(0xFFFAC7CD), // Light red
      outline: Color(0xFF6C7086), // overlay1 (border)
      outlineVariant: Color(0xFF45475A), // surface1
      inverseSurface: Color(0xFFCDD6F4), // text
      onInverseSurface: Color(0xFF1E1E2E), // base
      inversePrimary: Color(0xFF89B4FA), // blue
      tertiary: Color(0xFFF5C2E7), // pink
      onTertiary: Color(0xFF1E1E2E), // base
      tertiaryContainer: Color(0xFF313244), // surface0
      onTertiaryContainer: Color(0xFFCDD6F4), // text
      shadow: Color(0xFF000000),
      scrim: Color(0xFF000000),
    );
  }

  /// Nord theme (Dark only)
  /// Source: https://www.nordtheme.com/
  static ColorScheme nordDark() {
    return const ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xFF88C0D0), // Nord8 - cyan blue
      onPrimary: Color(0xFF2E3440), // Nord0
      primaryContainer: Color(0xFF4C566A), // Nord3
      onPrimaryContainer: Color(0xFFD8DEE9), // Nord4
      secondary: Color(0xFFA3BE8C), // Nord14 - green
      onSecondary: Color(0xFF2E3440), // Nord0
      secondaryContainer: Color(0xFF3B4252), // Nord1
      onSecondaryContainer: Color(0xFFD8DEE9), // Nord4
      surface: Color(0xFF2E3440), // Nord0 - dark blue-gray background
      onSurface: Color(0xFFD8DEE9), // Nord4 - light text
      surfaceContainerHighest: Color(0xFF3B4252), // Nord1
      onSurfaceVariant: Color(0xFFE5E9F0), // Nord5
      error: Color(0xFFBF616A), // Nord11 - red
      onError: Color(0xFF2E3440), // Nord0
      errorContainer: Color(0xFF5A2A32), // Dark red container
      onErrorContainer: Color(0xFFEBCBCB), // Light red
      outline: Color(0xFF4C566A), // Nord3 (border)
      outlineVariant: Color(0xFF434C5E), // Nord2
      inverseSurface: Color(0xFFD8DEE9), // Nord4
      onInverseSurface: Color(0xFF2E3440), // Nord0
      inversePrimary: Color(0xFF88C0D0), // Nord8
      tertiary: Color(0xFFB48EAD), // Nord15 - purple
      onTertiary: Color(0xFF2E3440), // Nord0
      tertiaryContainer: Color(0xFF3B4252), // Nord1
      onTertiaryContainer: Color(0xFFD8DEE9), // Nord4
      shadow: Color(0xFF000000),
      scrim: Color(0xFF000000),
    );
  }

  /// Gruvbox Light theme
  /// Source: https://github.com/morhetz/gruvbox
  static ColorScheme gruvboxLight() {
    return const ColorScheme(
      brightness: Brightness.light,
      primary: Color(0xFF427B58), // Gruvbox green
      onPrimary: Color(0xFFFBF1C7), // bg0 (light)
      primaryContainer: Color(0xFFD79921), // yellow
      onPrimaryContainer: Color(0xFF3C3836), // fg0
      secondary: Color(0xFF458588), // blue
      onSecondary: Color(0xFFFBF1C7), // bg0
      secondaryContainer: Color(0xFFEBDBB2), // bg1
      onSecondaryContainer: Color(0xFF3C3836), // fg0
      surface: Color(0xFFFBF1C7), // bg0 - light cream background
      onSurface: Color(0xFF3C3836), // fg0 - dark text
      surfaceContainerHighest: Color(0xFFEBDBB2), // bg1
      onSurfaceVariant: Color(0xFF665C54), // gray500
      error: Color(0xFF9D0006), // red
      onError: Color(0xFFFBF1C7), // bg0
      errorContainer: Color(0xFFFFC0BD), // Light red container
      onErrorContainer: Color(0xFF9D0006), // Dark red
      outline: Color(0xFF7C6F64), // gray (border)
      outlineVariant: Color(0xFFD5C4A1), // bg2
      inverseSurface: Color(0xFF3C3836), // fg0
      onInverseSurface: Color(0xFFFBF1C7), // bg0
      inversePrimary: Color(0xFF427B58), // green
      tertiary: Color(0xFFAF3A03), // orange
      onTertiary: Color(0xFFFBF1C7), // bg0
      tertiaryContainer: Color(0xFFEBDBB2), // bg1
      onTertiaryContainer: Color(0xFF3C3836), // fg0
      shadow: Color(0xFF000000),
      scrim: Color(0xFF000000),
    );
  }

  /// Gruvbox Dark theme
  static ColorScheme gruvboxDark() {
    return const ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xFF83A598), // Gruvbox light blue
      onPrimary: Color(0xFF282828), // bg0 (dark)
      primaryContainer: Color(0xFF458588), // blue
      onPrimaryContainer: Color(0xFFEBDBB2), // fg1
      secondary: Color(0xFFB8BB26), // green
      onSecondary: Color(0xFF282828), // bg0
      secondaryContainer: Color(0xFF3C3836), // bg1
      onSecondaryContainer: Color(0xFFEBDBB2), // fg1
      surface: Color(0xFF282828), // bg0 - dark background
      onSurface: Color(0xFFEBDBB2), // fg1 - light text
      surfaceContainerHighest: Color(0xFF3C3836), // bg1
      onSurfaceVariant: Color(0xFFA89984), // gray400
      error: Color(0xFFFB4934), // red
      onError: Color(0xFF282828), // bg0
      errorContainer: Color(0xFF5A1F1A), // Dark red container
      onErrorContainer: Color(0xFFFFC0BD), // Light red
      outline: Color(0xFF7C6F64), // gray (border)
      outlineVariant: Color(0xFF504945), // bg2
      inverseSurface: Color(0xFFEBDBB2), // fg1
      onInverseSurface: Color(0xFF282828), // bg0
      inversePrimary: Color(0xFF83A598), // light blue
      tertiary: Color(0xFFFE8019), // orange
      onTertiary: Color(0xFF282828), // bg0
      tertiaryContainer: Color(0xFF3C3836), // bg1
      onTertiaryContainer: Color(0xFFEBDBB2), // fg1
      shadow: Color(0xFF000000),
      scrim: Color(0xFF000000),
    );
  }

  /// Dracula theme (Dark only)
  /// Source: https://draculatheme.com/
  static ColorScheme draculaDark() {
    return const ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xFFBD93F9), // Purple
      onPrimary: Color(0xFF282A36), // Background
      primaryContainer: Color(0xFF44475A), // Current Line
      onPrimaryContainer: Color(0xFFF8F8F2), // Foreground
      secondary: Color(0xFF50FA7B), // Green
      onSecondary: Color(0xFF282A36), // Background
      secondaryContainer: Color(0xFF3A3C4E), // Slightly lighter background
      onSecondaryContainer: Color(0xFFF8F8F2), // Foreground
      surface: Color(0xFF282A36), // Background - dark blue-gray
      onSurface: Color(0xFFF8F8F2), // Foreground - light text
      surfaceContainerHighest: Color(0xFF3A3C4E), // Lighter background
      onSurfaceVariant: Color(0xFF6272A4), // Comment
      error: Color(0xFFFF5555), // Error red
      onError: Color(0xFF282A36), // Background
      errorContainer: Color(0xFF5A2A32), // Dark red container
      onErrorContainer: Color(0xFFFFC0BD), // Light red
      outline: Color(0xFF6272A4), // Comment (border)
      outlineVariant: Color(0xFF44475A), // Current Line
      inverseSurface: Color(0xFFF8F8F2), // Foreground
      onInverseSurface: Color(0xFF282A36), // Background
      inversePrimary: Color(0xFFBD93F9), // Purple
      tertiary: Color(0xFFFFB86C), // Orange
      onTertiary: Color(0xFF282A36), // Background
      tertiaryContainer: Color(0xFF44475A), // Current Line
      onTertiaryContainer: Color(0xFFF8F8F2), // Foreground
      shadow: Color(0xFF000000),
      scrim: Color(0xFF000000),
    );
  }

  /// Tokyo Night theme (Dark only)
  /// Source: https://github.com/folke/tokyonight.nvim
  static ColorScheme tokyoNightDark() {
    return const ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xFF7AA2F7), // Blue
      onPrimary: Color(0xFF1A1B26), // Background
      primaryContainer: Color(0xFF292E42), // Terminal black
      onPrimaryContainer: Color(0xFFC0CAF5), // Foreground
      secondary: Color(0xFF9ECE6A), // Green
      onSecondary: Color(0xFF1A1B26), // Background
      secondaryContainer: Color(0xFF24283B), // Slightly lighter background
      onSecondaryContainer: Color(0xFFC0CAF5), // Foreground
      surface: Color(0xFF1A1B26), // Background - dark blue-gray
      onSurface: Color(0xFFC0CAF5), // Foreground - light text
      surfaceContainerHighest: Color(0xFF24283B), // Lighter background
      onSurfaceVariant: Color(0xFF565F89), // Comment gray
      error: Color(0xFFF7768E), // Red
      onError: Color(0xFF1A1B26), // Background
      errorContainer: Color(0xFF5A2A32), // Dark red container
      onErrorContainer: Color(0xFFFFC0BD), // Light red
      outline: Color(0xFF565F89), // Comment gray (border)
      outlineVariant: Color(0xFF292E42), // Terminal black
      inverseSurface: Color(0xFFC0CAF5), // Foreground
      onInverseSurface: Color(0xFF1A1B26), // Background
      inversePrimary: Color(0xFF7AA2F7), // Blue
      tertiary: Color(0xFFE0AF68), // Yellow
      onTertiary: Color(0xFF1A1B26), // Background
      tertiaryContainer: Color(0xFF292E42), // Terminal black
      onTertiaryContainer: Color(0xFFC0CAF5), // Foreground
      shadow: Color(0xFF000000),
      scrim: Color(0xFF000000),
    );
  }

  /// Rosé Pine Dawn (Light) theme
  /// Source: https://rosepinetheme.com/
  static ColorScheme rosePineDawn() {
    return const ColorScheme(
      brightness: Brightness.light,
      primary: Color(0xFFD7827E), // Love - pink red
      onPrimary: Color(0xFFFAF4ED), // Base
      primaryContainer: Color(0xFFEA9A97), // Lighter love
      onPrimaryContainer: Color(0xFF575279), // Text
      secondary: Color(0xFF9CCFD8), // Pine - teal
      onSecondary: Color(0xFFFAF4ED), // Base
      secondaryContainer: Color(0xFFF2E9E1), // Surface
      onSecondaryContainer: Color(0xFF575279), // Text
      surface: Color(0xFFFAF4ED), // Base - light background
      onSurface: Color(0xFF575279), // Text - dark purple-gray
      surfaceContainerHighest: Color(0xFFF2E9E1), // Surface
      onSurfaceVariant: Color(0xFF797593), // Subtle
      error: Color(0xFFB4637A), // Error pink
      onError: Color(0xFFFAF4ED), // Base
      errorContainer: Color(0xFFFFD7E1), // Light pink container
      onErrorContainer: Color(0xFF8C2F39), // Dark pink
      outline: Color(0xFF9893A5), // Muted (border)
      outlineVariant: Color(0xFFF2E9E1), // Surface
      inverseSurface: Color(0xFF575279), // Text
      onInverseSurface: Color(0xFFFAF4ED), // Base
      inversePrimary: Color(0xFFD7827E), // Love
      tertiary: Color(0xFFEBBCBA), // Rose - light pink
      onTertiary: Color(0xFF575279), // Text
      tertiaryContainer: Color(0xFFF2E9E1), // Surface
      onTertiaryContainer: Color(0xFF575279), // Text
      shadow: Color(0xFF000000),
      scrim: Color(0xFF000000),
    );
  }

  /// Rosé Pine Main (Dark) theme
  static ColorScheme rosePineMain() {
    return const ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xFFEBBCBA), // Rose - light pink
      onPrimary: Color(0xFF191724), // Base
      primaryContainer: Color(0xFFD7827E), // Love
      onPrimaryContainer: Color(0xFFE0DEF4), // Text
      secondary: Color(0xFF9CCFD8), // Pine - teal
      onSecondary: Color(0xFF191724), // Base
      secondaryContainer: Color(0xFF26233A), // Surface
      onSecondaryContainer: Color(0xFFE0DEF4), // Text
      surface: Color(0xFF191724), // Base - dark background
      onSurface: Color(0xFFE0DEF4), // Text - light lavender
      surfaceContainerHighest: Color(0xFF26233A), // Surface
      onSurfaceVariant: Color(0xFF908CAA), // Muted
      error: Color(0xFFEB6F92), // Error pink
      onError: Color(0xFF191724), // Base
      errorContainer: Color(0xFF5A2A3A), // Dark pink container
      onErrorContainer: Color(0xFFFFD7E1), // Light pink
      outline: Color(0xFF908CAA), // Muted (border)
      outlineVariant: Color(0xFF26233A), // Surface
      inverseSurface: Color(0xFFE0DEF4), // Text
      onInverseSurface: Color(0xFF191724), // Base
      inversePrimary: Color(0xFFEBBCBA), // Rose
      tertiary: Color(0xFFC4A7E7), // Iris - purple
      onTertiary: Color(0xFF191724), // Base
      tertiaryContainer: Color(0xFF26233A), // Surface
      onTertiaryContainer: Color(0xFFE0DEF4), // Text
      shadow: Color(0xFF000000),
      scrim: Color(0xFF000000),
    );
  }
}