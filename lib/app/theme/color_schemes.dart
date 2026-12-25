import 'package:material_ui/material_ui.dart';

/// Custom color schemes for the RSVP Reader application.
/// 
/// Uses a custom seed color to avoid the default Flutter blue,
/// creating a more distinctive visual identity.
class ColorSchemes {
  // Seed color: Deep indigo/purple for a calm, focused reading experience
  static const Color seedColor = Color(0xFF5E35B1); // Deep Purple 600
  
  /// Light color scheme optimized for readability
  static ColorScheme light() {
    return ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: Brightness.light,
    );
  }
  
  /// Dark color scheme optimized for extended reading sessions
  static ColorScheme dark() {
    return ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: Brightness.dark,
    );
  }
}
