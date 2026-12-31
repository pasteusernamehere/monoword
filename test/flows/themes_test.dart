import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_app.dart';

/// Every theme on offer, with the background its palette defines.
const _backgrounds = {
  'Catppuccin Latte': Color(0xFFEFF1F5),
  'Catppuccin Mocha': Color(0xFF1E1E2E),
  'Dark': Color(0xFF1A1A1A),
  'Dracula': Color(0xFF282A36),
  'Gruvbox Dark': Color(0xFF282828),
  'Gruvbox Light': Color(0xFFFBF1C7),
  'Light': Color(0xFFFFF8E1),
  'Nord': Color(0xFF2E3440),
  'Rosé Pine Dawn': Color(0xFFFAF4ED),
  'Rosé Pine Main': Color(0xFF191724),
  'Solarized Dark': Color(0xFF002B36),
  'Solarized Light': Color(0xFFFDF6E3),
  'Tokyo Night': Color(0xFF1A1B26),
};

void main() {
  /// The colour actually painted behind the current screen.
  Color background(WidgetTester tester) => tester
      .widget<Material>(
        find
            .descendant(
              of: find.byType(Scaffold).last,
              matching: find.byType(Material),
            )
            .first,
      )
      .color!;

  Finder dropdown() => find.descendant(
        of: find.widgetWithText(ListTile, 'Theme'),
        matching: find.byType(DropdownButton<String>),
      );

  Future<void> choose(TestApp app, WidgetTester tester, String theme) async {
    await app.tap(dropdown());
    final option = find.text(theme).last;
    await tester.ensureVisible(option);
    await app.settle();
    await app.tap(option);
  }

  testWidgets('every theme can be chosen and recolours the app',
      (tester) async {
    final app = TestApp(tester);
    await app.launch();
    await app.tap(find.byTooltip('Settings'));

    final options = tester
        .widget<DropdownButton<String>>(dropdown())
        .items!
        .map((item) => item.value);
    expect(options, unorderedEquals([..._backgrounds.keys, 'System']));

    for (final MapEntry(key: theme, value: color) in _backgrounds.entries) {
      await choose(app, tester, theme);
      expect(background(tester), color, reason: theme);
    }
  });

  testWidgets('a theme reaches every screen and survives a restart',
      (tester) async {
    const dracula = Color(0xFF282A36);
    final app = TestApp(tester);
    await app.openReader();
    await app.tap(find.byTooltip('Settings'));
    await choose(app, tester, 'Dracula');
    await app.tap(find.byTooltip('Back'));
    expect(background(tester), dracula, reason: 'reader');
    expect(
      tester.widget<Text>(find.text('c1w0')).style!.color,
      const Color(0xFFF8F8F2),
    );

    await app.tap(find.byTooltip('View Bookmarks'));
    expect(background(tester), dracula, reason: 'bookmarks');

    await app.launch();
    expect(find.text('Library'), findsOneWidget);
    expect(background(tester), dracula, reason: 'library');
  });

  testWidgets('System follows the device', (tester) async {
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final app = TestApp(tester);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await app.launch();
    expect(background(tester), const Color(0xFFFFF8E1));
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await app.settle();
    expect(background(tester), const Color(0xFF1A1A1A));
  });
}
