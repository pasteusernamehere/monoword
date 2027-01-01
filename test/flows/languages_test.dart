import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monoword/core/platform/document_picker.dart';

import '../helpers/test_app.dart';

void main() {
  testWidgets('the app speaks the language of the device', (tester) async {
    final app = TestApp(tester, locale: const Locale('fr', 'CA'));
    await app.openReader(chapter: 5);
    expect(find.text('Livre'), findsOneWidget);
    // French puts a special space before the sign.
    expect(find.textContaining(RegExp(r'^50\s%$')), findsOneWidget);
    expect(find.byTooltip('Avancer de 3 mots'), findsOneWidget);

    await app.tap(find.byTooltip('Paramètres'));
    expect(find.text('24,0 pt'), findsOneWidget);
    // Flutter's own text is translated as well.
    final context = tester.element(find.text('Paramètres'));
    expect(MaterialLocalizations.of(context).closeButtonLabel, 'Fermer');
  });

  testWidgets('a choice is stored the same in every language', (tester) async {
    final app = TestApp(tester, locale: const Locale('de'));
    await app.launch();
    await app.tap(find.byTooltip('Einstellungen'));
    await app.tap(find.byType(DropdownButton<String>).first);
    await app.tap(find.text('Dunkel').last);
    expect(app.settings.themeMode, 'Dark');
    expect(
      (await app.run(app.db.getSettings))['themeMode'],
      'Dark',
    );
  });

  testWidgets('a failed import is explained in the language', (tester) async {
    final app = TestApp(tester, locale: const Locale('es', 'MX'));
    app.picker.file = PickedFile(name: 'x.epub', bytes: Uint8List(4));
    await app.launch();
    await tester.tap(find.text('Importar libro'));
    await app.pumpUntil(() => find.byType(SnackBar).evaluate().isNotEmpty);
    expect(find.textContaining('Error al importar.'), findsOneWidget);
    await app.settle();
  });

  testWidgets('the privacy policy is translated', (tester) async {
    final app = TestApp(tester, locale: const Locale('de'));
    await app.launch();
    await app.tap(find.byTooltip('Einstellungen'));
    for (final link in ['Über MonoWord', 'Datenschutzerklärung lesen']) {
      await tester.scrollUntilVisible(
        find.text(link),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(find.text(link));
      await app.settle();
      await app.tap(find.text(link));
    }
    expect(find.textContaining('MonoWord erhebt keine Daten.'), findsOneWidget);
  });

  testWidgets('a language that was not translated falls back to English',
      (tester) async {
    await TestApp(tester, locale: const Locale('ja', 'JP')).launch();
    expect(find.text('Your library is empty'), findsOneWidget);
  });
}
