import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rsvp_reader/features/reader/presentation/rsvp_reader_screen.dart';

void main() {
  testWidgets('displays initial state with play prompt', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: RsvpReaderScreen(sampleWords: ['Hello', 'world']),
      ),
    );
    
    // Should show prompt to start reading
    expect(find.text('Tap play to start reading'), findsOneWidget);
    
    // Should have play button
    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
  });
  
  testWidgets('displays WPM slider', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: RsvpReaderScreen(sampleWords: ['Hello', 'world']),
      ),
    );
    
    // Should have WPM display
    expect(find.text('300 WPM'), findsOneWidget);
    
    // Should have slider
    expect(find.byType(Slider), findsOneWidget);
  });
}
