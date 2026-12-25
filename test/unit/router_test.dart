import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:rsvp_reader/app/router.dart';

void main() {
  group('App Router', () {
    testWidgets('initial route is library', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            routerConfig: createRouter(),
          ),
        ),
      );

      expect(find.text('Library'), findsOneWidget);
    });
  });
}
