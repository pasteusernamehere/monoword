import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rsvp_reader/features/reader/presentation/rsvp_reader_screen.dart';

void main() {
  group('Playback Controls', () {
    testWidgets('has navigation buttons', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: RsvpReaderScreen(sampleWords: ['Hello', 'world', 'test']),
        ),
      );
      
      // Should have skip forward/backward buttons
      expect(find.byIcon(Icons.skip_next), findsOneWidget);
      expect(find.byIcon(Icons.skip_previous), findsOneWidget);
    });
    
    testWidgets('has restart button', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: RsvpReaderScreen(sampleWords: ['Hello', 'world']),
        ),
      );
      
      // Should have restart button
      expect(find.byIcon(Icons.replay), findsOneWidget);
    });
  });
}
