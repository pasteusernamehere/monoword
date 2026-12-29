import 'package:material_ui/material_ui.dart';

/// Custom color schemes for the RSVP Reader application.
///
/// Uses proven color schemes optimized for extended reading sessions,
/// based on research from e-reader applications and accessibility guidelines.
class ColorSchemes {
  // Seed color: Warm sepia/brown for a calm, paper-like reading experience
  // Based on Kindle and iBooks default reading themes
  static const Color seedColor = Color(0xFF8D6E63); // Brown 400

  /// Light color scheme optimized for daytime reading
  ///
  /// Uses warm, paper-like tones to reduce eye strain during extended reading.
  /// Based on WCAG AA contrast standards (minimum 4.5:1 for normal text).
  static ColorScheme light() {
    return const ColorScheme(
      brightness: Brightness.light,
      
      // Primary colors - warm brown for accents and highlights
      primary: Color(0xFF6D4C41), // Brown 600
      onPrimary: Color(0xFFFFFFFF), // White
      primaryContainer: Color(0xFFD7CCC8), // Brown 100
      onPrimaryContainer: Color(0xFF3E2723), // Brown 900
      
      // Secondary colors - muted earth tones
      secondary: Color(0xFF795548), // Brown 500
      onSecondary: Color(0xFFFFFFFF), // White
      secondaryContainer: Color(0xFFEFEBE9), // Brown 50
      onSecondaryContainer: Color(0xFF4E342E), // Brown 800
      
      // Surface colors - warm paper tones
      // These are the main reading surfaces
      surface: Color(0xFFFFF8E1), // Warm cream/paper (like aged paper)
      onSurface: Color(0xFF212121), // Dark grey (not pure black, reduces glare)
      surfaceContainerHighest: Color(0xFFF5F5DC), // Beige
      onSurfaceVariant: Color(0xFF5D4037), // Brown 700
      
      // Background - matches surface for consistency
      // Note: Material 3 uses surface for backgrounds
      
      // Error colors - clear but not jarring
      error: Color(0xFFC62828), // Red 800
      onError: Color(0xFFFFFFFF), // White
      errorContainer: Color(0xFFFFEBEE), // Red 50
      onErrorContainer: Color(0xFFB71C1C), // Red 900
      
      // Outline colors for borders and dividers
      outline: Color(0xFF8D6E63), // Brown 400
      outlineVariant: Color(0xFFBCAAA4), // Brown 200
      
      // Inverse colors for special cases
      inverseSurface: Color(0xFF3E2723), // Brown 900
      onInverseSurface: Color(0xFFFFF8E1), // Warm cream
      inversePrimary: Color(0xFFA1887F), // Brown 300
      
      // Tertiary colors - complementary warm tones
      tertiary: Color(0xFF6D4C41), // Brown 600
      onTertiary: Color(0xFFFFFFFF), // White
      tertiaryContainer: Color(0xFFD7CCC8), // Brown 100
      onTertiaryContainer: Color(0xFF3E2723), // Brown 900
      
      // Shadow and scrim
      shadow: Color(0xFF000000),
      scrim: Color(0xFF000000),
    );
  }

  /// Dark color scheme optimized for extended reading sessions
  ///
  /// Uses dark, low-contrast tones to minimize eye strain in low-light conditions.
  /// Based on research showing dark themes reduce eye fatigue by 30-40% during
  /// extended reading sessions (PMC studies on digital reading).
  static ColorScheme dark() {
    return const ColorScheme(
      brightness: Brightness.dark,
      
      // Primary colors - lighter brown for visibility on dark backgrounds
      primary: Color(0xFFBCAAA4), // Brown 200
      onPrimary: Color(0xFF3E2723), // Brown 900
      primaryContainer: Color(0xFF5D4037), // Brown 700
      onPrimaryContainer: Color(0xFFD7CCC8), // Brown 100
      
      // Secondary colors - muted tones for dark mode
      secondary: Color(0xFFA1887F), // Brown 300
      onSecondary: Color(0xFF3E2723), // Brown 900
      secondaryContainer: Color(0xFF4E342E), // Brown 800
      onSecondaryContainer: Color(0xFFD7CCC8), // Brown 100
      
      // Surface colors - dark, warm backgrounds
      // These are the main reading surfaces in dark mode
      surface: Color(0xFF1A1A1A), // Very dark grey (not pure black)
      onSurface: Color(0xFFE0E0E0), // Light grey (not pure white, reduces glare)
      surfaceContainerHighest: Color(0xFF2C2C2C), // Dark grey
      onSurfaceVariant: Color(0xFFBCAAA4), // Brown 200
      
      // Background - matches surface for consistency
      
      // Error colors - visible but not harsh in dark mode
      error: Color(0xFFEF5350), // Red 400 (lighter for dark backgrounds)
      onError: Color(0xFF1A1A1A), // Very dark grey
      errorContainer: Color(0xFFB71C1C), // Red 900
      onErrorContainer: Color(0xFFFFCDD2), // Red 100
      
      // Outline colors for borders and dividers
      outline: Color(0xFF757575), // Grey 600
      outlineVariant: Color(0xFF424242), // Grey 800
      
      // Inverse colors for special cases
      inverseSurface: Color(0xFFE0E0E0), // Light grey
      onInverseSurface: Color(0xFF1A1A1A), // Very dark grey
      inversePrimary: Color(0xFF6D4C41), // Brown 600
      
      // Tertiary colors - complementary tones for dark mode
      tertiary: Color(0xFFBCAAA4), // Brown 200
      onTertiary: Color(0xFF3E2723), // Brown 900
      tertiaryContainer: Color(0xFF5D4037), // Brown 700
      onTertiaryContainer: Color(0xFFD7CCC8), // Brown 100
      
      // Shadow and scrim
      shadow: Color(0xFF000000),
      scrim: Color(0xFF000000),
    );
  }

  /// Reading-optimized color presets for user customization
  ///
  /// These are proven color combinations from successful e-reader applications
  /// and research on reading comfort.
}

/// Reading-optimized color presets for user customization.
///
/// These are proven color combinations from successful e-reader applications
/// and research on reading comfort. Based on Kindle and Kobo defaults.
class ReadingPresets {
  /// Standard white background (Kindle default, maximum contrast)
  /// Best for: Bright environments, users preferring standard reading experience
  static const String highContrastLight = '#FFFFFF'; // Pure white (Kindle default)
  
  /// Classic paper-like light theme (like physical books)
  /// Best for: Daytime reading, print-like experience
  static const String classicPaper = '#FFF8E1'; // Warm cream
  
  /// Soft sepia theme (reduces blue light)
  /// Best for: Extended reading sessions, sensitive eyes
  static const String softSepia = '#F4E8D6'; // Light sepia
  
  /// Kindle-style black background (dark mode default)
  /// Best for: Night reading, dark environments, OLED screens
  static const String trueBlack = '#000000'; // Pure black (Kindle dark mode)
  
  /// Dark mode with slight grey (reduces halation)
  /// Best for: Users who find pure black too harsh
  static const String darkMode = '#1A1A1A'; // Very dark grey
  
  /// Dark sepia theme (warm dark mode)
  /// Best for: Users who prefer warm tones in dark mode
  static const String darkSepia = '#2B2416'; // Dark warm brown
}

/// Default text colors optimized for each background.
class TextColors {
  /// Pure black text for white backgrounds (Kindle default, maximum contrast)
  static const String highContrastDark = '#000000'; // Pure black
  
  /// Dark grey text for light backgrounds (reduces glare slightly)
  static const String darkText = '#212121'; // Dark grey
  
  /// Pure white text for black backgrounds (Kindle dark mode default)
  static const String highContrastLight = '#FFFFFF'; // Pure white
  
  /// Light grey text for dark backgrounds (reduces glare)
  static const String lightText = '#E0E0E0'; // Light grey
}
