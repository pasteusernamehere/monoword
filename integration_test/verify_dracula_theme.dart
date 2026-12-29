import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:monoword/main.dart' as app;
import 'package:monoword/app/theme/reading_themes.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Verify Dracula theme is applied correctly', (WidgetTester tester) async {
    app.main();
    await tester.pumpAndSettle(const Duration(seconds: 3));

    // Get the current theme
    final context = tester.element(find.text('Library'));
    final currentTheme = Theme.of(context);
    
    final dracula = ReadingThemes.draculaDark();

    // Check if we're using Dracula
    expect(
      currentTheme.colorScheme.surface,
      equals(dracula.surface),
      reason: 'Should be using Dracula surface color',
    );

    // Check the empty state icon color
    final emptyIcon = find.byIcon(Icons.menu_book);
    if (emptyIcon.evaluate().isNotEmpty) {
      final iconWidget = tester.widget<Icon>(emptyIcon.first);
      expect(
        iconWidget.color,
        equals(dracula.onSurfaceVariant),
        reason: 'Empty state icon should use Dracula onSurfaceVariant',
      );
    }

    // Check the empty state text
    final emptyText = find.text('Your library is empty');
    if (emptyText.evaluate().isNotEmpty) {
      final textWidget = tester.widget<Text>(emptyText);
      expect(
        textWidget.style?.color,
        equals(dracula.onSurfaceVariant),
        reason: 'Empty state text should use Dracula onSurfaceVariant',
      );
    }
  });
}