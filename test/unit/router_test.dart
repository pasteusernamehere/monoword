import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:rsvp_reader/app/router.dart';

void main() {
  group('App Router', () {
    testWidgets('initial route is library', (WidgetTester tester) async {
      final router = createTestRouter();
      
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
        ),
      );
      
      // Wait for initial route to settle
      await tester.pumpAndSettle();
      
      expect(router.routerDelegate.currentConfiguration.matches.first.matchedLocation, '/');
    });
  });
}
