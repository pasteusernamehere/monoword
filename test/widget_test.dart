import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rsvp_reader/main.dart';

void main() {
  testWidgets('RSVP Reader app smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const RSVPReaderApp());
    
    // Pump a few frames to let the app initialize
    await tester.pump();
    await tester.pump(Duration(milliseconds: 100));

    // Just verify the app builds without throwing an exception
    expect(tester.takeException(), isNull);
  });
}
