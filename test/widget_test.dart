import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rsvp_reader/main.dart';

void main() {
  testWidgets('RSVP Reader app smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const RSVPReaderApp());

    // Verify that the app loads without crashing
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
