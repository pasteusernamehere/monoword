import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:rsvp_reader/app/router.dart';
import 'package:rsvp_reader/core/storage/database_provider.dart';
import 'package:rsvp_reader/core/storage/database.dart';

void main() {
  group('App Router', () {
    testWidgets('initial route is library', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(AppDatabase.forTesting()),
          ],
          child: MaterialApp.router(
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: const [Locale('en', 'US')],
            routerConfig: createRouter(),
          ),
        ),
      );

      // Pump a few frames to let the app initialize
      await tester.pump();
      await tester.pump(Duration(milliseconds: 100));

      expect(find.text('Library'), findsOneWidget);
    });
  });
}