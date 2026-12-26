import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:rsvp_reader/main.dart';

void main() {
  testWidgets('App launches without ProviderScope error', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const ProviderScope(child: RSVPReaderApp()));
    await tester.pumpAndSettle();

    // Verify the app loads without throwing an exception
    expect(tester.takeException(), isNull);
  });

  testWidgets('Library screen displays', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: RSVPReaderApp()));
    await tester.pumpAndSettle();

    // Verify Library screen is shown
    expect(find.text('Library'), findsOneWidget);
  });

  testWidgets('Import button exists', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: RSVPReaderApp()));
    await tester.pumpAndSettle();

    // Verify Import button is present
    expect(find.text('Import Book'), findsOneWidget);
    expect(find.byIcon(Icons.add), findsOneWidget);
  });
}
