import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:monoword/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Check what theme mode is selected', (WidgetTester tester) async {
    app.main();
    await tester.pumpAndSettle(const Duration(seconds: 3));

    // Navigate to settings to check current theme
    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle(const Duration(milliseconds: 500));

    // Find the theme dropdown and check its value
    final themeDropdown = find.byType(DropdownButton<String>).first;
    final dropdownWidget = tester.widget<DropdownButton<String>>(themeDropdown);
    
    print('\n=== CURRENT THEME SELECTION ===');
    print('Selected theme mode: ${dropdownWidget.value}');
    print('');
    print('Expected for Dracula: "Dracula"');
    print('Match: ${dropdownWidget.value == "Dracula"}');
  });
}