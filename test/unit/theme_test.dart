import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rsvp_reader/app/theme/app_theme.dart';

void main() {
  group('AppTheme', () {
    test('light theme uses light color scheme', () {
      final theme = AppTheme.light();
      expect(theme.brightness, Brightness.light);
    });
    
    test('dark theme uses dark color scheme', () {
      final theme = AppTheme.dark();
      expect(theme.brightness, Brightness.dark);
    });
  });
}
