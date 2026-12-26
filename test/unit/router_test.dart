import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:rsvp_reader/app/router.dart';

void main() {
  group('App Router', () {
    testWidgets('initial route is library', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [
              Locale('en', 'US'),
            ],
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
