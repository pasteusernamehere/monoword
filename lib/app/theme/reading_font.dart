import 'package:flutter/painting.dart';

/// Maps the "Font Family" setting to fonts available on the device.
///
/// Android resolves the generic family names itself; iOS does not know them and
/// uses the named fallbacks.
abstract final class ReadingFont {
  static TextStyle forSetting(String setting) => switch (setting) {
        'Serif' => const TextStyle(
            fontFamily: 'serif',
            fontFamilyFallback: ['Georgia', 'Times New Roman'],
          ),
        'Sans-serif' => const TextStyle(
            fontFamily: 'sans-serif',
            fontFamilyFallback: ['Helvetica Neue', 'Arial'],
          ),
        'Monospace' => const TextStyle(
            fontFamily: 'monospace',
            fontFamilyFallback: ['Menlo', 'Courier New'],
          ),
        _ => const TextStyle(),
      };
}
