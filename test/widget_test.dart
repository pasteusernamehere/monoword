import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rsvp_reader/main.dart';

void main() {
  testWidgets('RSVP Reader app smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const RSVPReaderApp());
    
    // Just verify the app builds without throwing an exception
    // The actual UI testing is done in more specific widget tests
    expect(tester.takeException(), isNull);
  });
}
