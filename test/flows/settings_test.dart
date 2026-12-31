import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_app.dart';

void main() {
  Future<TestApp> open(WidgetTester tester) async {
    final app = TestApp(tester);
    await app.launch();
    await app.tap(find.byTooltip('Settings'));
    expect(find.text('Reading Speed'), findsOneWidget);
    return app;
  }

  Future<void> scrollTo(TestApp app, WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(finder);
    await app.settle();
  }

  /// The [type] of control on the same row as [label].
  Finder control(String label, Type type) => find.descendant(
        of: find
            .ancestor(of: find.text(label), matching: find.byType(ListTile))
            .first,
        matching: find.byType(type),
      );

  Future<void> dragToEnd(
    TestApp app,
    WidgetTester tester,
    Finder slider,
  ) async {
    final rect = tester.getRect(slider);
    await tester.dragFrom(rect.center, Offset(rect.width, 0));
    await app.settle();
  }

  testWidgets('the speed and size sliders work and are remembered',
      (tester) async {
    final app = await open(tester);

    await dragToEnd(app, tester, control('Default WPM', Slider));
    expect(find.text('1000 words per minute'), findsOneWidget);
    await dragToEnd(app, tester, control('Font Size', Slider));
    expect(find.text('48.0 pt'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget, reason: 'no swipe back');

    await app.launch();
    expect((app.settings.defaultWpm, app.settings.fontSize), (1000, 48));
  });

  testWidgets('every pause slider changes its own multiplier', (tester) async {
    final app = await open(tester);
    await scrollTo(app, tester, find.text('Pause Multipliers'));
    await app.tap(find.text('Pause Multipliers'));

    final sliders = {
      'Comma': (3.0, () => app.settings.pauses.comma),
      'Period': (4.0, () => app.settings.pauses.period),
      'Question Mark': (4.0, () => app.settings.pauses.questionMark),
      'Exclamation': (4.0, () => app.settings.pauses.exclamation),
      'Semicolon': (3.0, () => app.settings.pauses.semicolon),
      'Colon': (3.0, () => app.settings.pauses.colon),
      'Paragraph': (5.0, () => app.settings.pauses.paragraph),
    };
    List<double> values() => [for (final s in sliders.values) s.$2()];

    for (final (i, MapEntry(key: label, value: (max, _)))
        in sliders.entries.indexed) {
      final expected = values()..[i] = max;
      await scrollTo(app, tester, find.text(label));
      final row = find
          .ancestor(of: find.text(label), matching: find.byType(Column))
          .first;
      await dragToEnd(
        app,
        tester,
        find.descendant(of: row, matching: find.byType(Slider)),
      );
      expect(values(), expected, reason: label);
      expect(
        find.descendant(of: row, matching: find.text('${max}x')),
        findsOneWidget,
      );
    }

    final changed = values();
    await app.launch();
    expect(values(), changed);
  });

  testWidgets('the switches work and are remembered', (tester) async {
    final app = await open(tester);
    for (final label in ['Automatic Resume', 'Keep Screen Awake']) {
      await scrollTo(app, tester, find.text(label));
      await app.tap(find.text(label));
    }
    expect(app.settings.autoResumeEnabled, isFalse);
    expect(app.settings.keepScreenAwake, isFalse);

    await app.launch();
    expect(app.settings.autoResumeEnabled, isFalse);
    expect(app.settings.keepScreenAwake, isFalse);
  });

  testWidgets('the font applies to the reader', (tester) async {
    final app = TestApp(tester);
    await app.openReader();
    TextStyle style() => tester.widget<Text>(find.text('c1w0')).style!;
    expect(style().fontFamily, isNull);

    // Opened from the reader, so back returns there.
    await app.tap(find.byTooltip('Settings'));
    for (final (name, family) in [
      ('Serif', 'serif'),
      ('Sans-serif', 'sans-serif'),
      ('Monospace', 'monospace'),
    ]) {
      await scrollTo(app, tester, find.text('Font Family'));
      await app.tap(control('Font Family', DropdownButton<String>));
      await app.tap(find.text(name).last);
      expect(app.settings.fontFamily, name);
      await app.tap(find.byTooltip('Back'));
      expect(style().fontFamily, family);
      await app.tap(find.byTooltip('Settings'));
    }
  });

  testWidgets('the orientation can be chosen', (tester) async {
    final app = await open(tester);
    // Landscape is left out: turning a real device would disturb other tests.
    // settings_controller_test covers what each choice requests.
    for (final choice in ['Portrait', 'System']) {
      await scrollTo(app, tester, find.text('Screen Orientation'));
      await app.tap(control('Screen Orientation', DropdownButton<String>));
      await app.tap(find.text(choice).last);
      expect(app.settings.screenOrientation, choice);
    }
  });

  testWidgets('reset asks first, then restores every default', (tester) async {
    final app = await open(tester);
    await dragToEnd(app, tester, control('Default WPM', Slider));

    Future<void> reset(String answer) async {
      await scrollTo(app, tester, find.text('Reset to Defaults'));
      await app.tap(find.text('Reset to Defaults'));
      expect(find.text('Reset All Settings'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(answer),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      await app.settle();
    }

    await reset('Cancel');
    expect(app.settings.defaultWpm, 1000);
    await reset('Reset');
    expect(app.settings.defaultWpm, 300);
    await app.launch();
    expect(app.settings.defaultWpm, 300);
  });
}
