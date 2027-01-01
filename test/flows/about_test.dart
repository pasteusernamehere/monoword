import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monoword/app/version.dart';

import '../helpers/test_app.dart';

void main() {
  Future<TestApp> open(WidgetTester tester, [TestApp? existing]) async {
    final app = existing ?? TestApp(tester);
    await app.launch();
    await app.tap(find.byTooltip('Settings'));
    await tester.scrollUntilVisible(
      find.text('About MonoWord'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await app.settle();
    await app.tap(find.text('About MonoWord'));
    return app;
  }

  /// The app icon on the current screen.
  String icon(WidgetTester tester) => (tester
          .widgetList<Image>(find.byType(Image))
          .last
          .image as AssetImage)
      .assetName;

  testWidgets('shows the app icon that suits the theme', (tester) async {
    for (final (theme, file) in [('Light', 'light'), ('Nord', 'dark')]) {
      final app = TestApp(tester);
      await app.run(() => app.db.saveSettings({'themeMode': theme}));
      await open(tester, app);
      expect(icon(tester), 'assets/images/app_icon_$file.png');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('shows the version and licence', (tester) async {
    final app = await open(tester);
    expect(find.text('MonoWord'), findsOneWidget);
    expect(find.text('Version $appVersion'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('Permission is hereby granted'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await app.tap(find.byTooltip('Back'));
    expect(find.text('Reset to Defaults'), findsOneWidget);
  });

  testWidgets('shows the privacy policy', (tester) async {
    final app = await open(tester);
    final button = find.text('Read Privacy Policy');
    await tester.scrollUntilVisible(
      button,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await app.settle();
    await app.tap(button);

    expect(find.text('Privacy policy'), findsOneWidget);
    expect(find.textContaining('MonoWord collects no data.'), findsOneWidget);
    final contact = find.textContaining(
      'https://github.com/pasteusernamehere/monoword/issues',
    );
    await tester.scrollUntilVisible(
      contact,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    // The policy is written in Markdown; its marks are not for readers.
    expect(find.textContaining('**'), findsNothing);
    expect(find.textContaining(']('), findsNothing);

    await app.tap(find.byTooltip('Back'));
    expect(find.text('About MonoWord'), findsOneWidget);
  });

  testWidgets('lists the open source licences', (tester) async {
    final app = await open(tester);
    final button = find.text('View Open Source Licenses');
    await tester.scrollUntilVisible(
      button,
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await app.settle();
    await tester.tap(button);
    await app.pumpUntil(() => find.text('drift').evaluate().isNotEmpty);

    expect(find.byType(LicensePage), findsOneWidget);
    expect(icon(tester), startsWith('assets/images/app_icon_'));
    expect(find.text('Licenses'), findsOneWidget);
    expect(find.text('MonoWord'), findsOneWidget);
    await app.tap(find.byType(BackButton));
    expect(find.byType(LicensePage), findsNothing);
  });
}
