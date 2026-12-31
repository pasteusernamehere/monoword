import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_app.dart';

void main() {
  Future<TestApp> open(WidgetTester tester) async {
    final app = TestApp(tester);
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

  testWidgets('shows the version and licence', (tester) async {
    final app = await open(tester);
    expect(find.text('MonoWord'), findsOneWidget);
    expect(find.text('Version 1.0.0'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('Permission is hereby granted'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await app.tap(find.byTooltip('Back'));
    expect(find.text('Reset to Defaults'), findsOneWidget);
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
    expect(find.text('Licenses'), findsOneWidget);
    expect(find.text('MonoWord'), findsOneWidget);
    await app.tap(find.byType(BackButton));
    expect(find.byType(LicensePage), findsNothing);
  });
}
