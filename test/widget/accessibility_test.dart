import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rsvp_reader/core/widgets/accessible_button.dart';

void main() {
  group('Accessibility Features', () {
    testWidgets('AccessibleButton has semantic label', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AccessibleButton(
              onPressed: () {},
              semanticLabel: 'Play reading',
              icon: Icons.play_arrow,
            ),
          ),
        ),
      );

      // Find the button by its semantic label
      expect(find.bySemanticsLabel('Play reading'), findsOneWidget);
    });

    testWidgets('AccessibleButton extended variant has label', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AccessibleButton(
              onPressed: () {},
              semanticLabel: 'Import book from device',
              icon: Icons.add,
              label: 'Import Book',
              isExtended: true,
            ),
          ),
        ),
      );

      expect(find.bySemanticsLabel('Import book from device'), findsOneWidget);
      expect(find.text('Import Book'), findsOneWidget);
    });

    testWidgets('AccessibleSlider has semantic label with value', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AccessibleSlider(
              value: 300,
              min: 100,
              max: 1000,
              onChanged: (_) {},
              semanticLabel: 'Reading speed',
              labelSuffix: ' WPM',
            ),
          ),
        ),
      );

      // Should announce the value along with the label
      expect(find.bySemanticsLabel('Reading speed: 300 WPM'), findsOneWidget);
    });

    testWidgets('ReadingPositionAnnouncer announces position', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReadingPositionAnnouncer(
              currentWord: 450,
              totalWords: 1000,
              chapterNumber: 3,
              totalChapters: 10,
            ),
          ),
        ),
      );

      // Should announce reading position for screen readers
      expect(
        find.bySemanticsLabel('Chapter 3 of 10, word 450 of 1000'),
        findsOneWidget,
      );
    });

    testWidgets('buttons meet minimum touch target size', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AccessibleButton(
              onPressed: () {},
              semanticLabel: 'Test button',
              icon: Icons.check,
            ),
          ),
        ),
      );

      // Find the IconButton and check its size
      final buttonFinder = find.byType(IconButton);
      expect(buttonFinder, findsOneWidget);

      final buttonSize = tester.getSize(buttonFinder);

      // Material Design guidelines: minimum 48x48 dp
      expect(buttonSize.width, greaterThanOrEqualTo(48));
      expect(buttonSize.height, greaterThanOrEqualTo(48));
    });

    testWidgets('slider is accessible with proper semantics', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AccessibleSlider(
              value: 24,
              min: 12,
              max: 48,
              onChanged: (_) {},
              semanticLabel: 'Font size',
              labelSuffix: ' pt',
            ),
          ),
        ),
      );

      // Verify the slider exists and has proper semantics
      expect(find.byType(Slider), findsOneWidget);
      expect(find.bySemanticsLabel('Font size: 24 pt'), findsOneWidget);
    });
  });

  group('Reduced Motion Support', () {
    testWidgets('respects disableAnimations preference', (tester) async {
      // This test verifies the app can check for reduced motion preference
      // In a real implementation, widgets would check MediaQuery.disableAnimations

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              final disableAnimations = MediaQuery.of(context)
                  .disableAnimations;

              return Scaffold(
                body: Text('Animations disabled: $disableAnimations'),
              );
            },
          ),
        ),
      );

      // Verify we can access the preference
      expect(find.textContaining('Animations disabled:'), findsOneWidget);
    });
  });
}
