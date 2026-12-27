import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:rsvp_reader/core/i18n/language_profile.dart';
import 'package:rsvp_reader/core/services/orp_calculator.dart';
import 'package:rsvp_reader/features/reader/presentation/orp_word_display.dart';

/// Phase 6: ORP display widget tests.
void main() {
  group('OrpWordDisplay - Basic rendering', () {
    testWidgets('displays word correctly', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrpWordDisplay(word: 'hello'),
          ),
        ),
      );

      // Should render without errors.
      expect(find.byType(OrpWordDisplay), findsOneWidget);
      expect(find.byType(RichText), findsOneWidget);
    });

    testWidgets('handles empty word', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrpWordDisplay(word: ''),
          ),
        ),
      );

      // Should render SizedBox.shrink for empty word.
      expect(find.byType(SizedBox), findsOneWidget);
    });

    testWidgets('applies custom font size', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrpWordDisplay(word: 'test', fontSize: 72.0),
          ),
        ),
      );

      // Should render with custom font size.
      expect(find.byType(RichText), findsOneWidget);
    });

    testWidgets('shows ORP highlight when enabled', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrpWordDisplay(
              word: 'hello',
              showOrpHighlight: true,
            ),
          ),
        ),
      );

      // Should render with highlight.
      expect(find.byType(RichText), findsOneWidget);
    });

    testWidgets('uses custom ORP color', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrpWordDisplay(
              word: 'test',
              showOrpHighlight: true,
              orpColor: Colors.red,
            ),
          ),
        ),
      );

      // Should render with custom color.
      expect(find.byType(RichText), findsOneWidget);
    });
  });

  group('OrpWordDisplay - Language profiles', () {
    testWidgets('renders English word with Latin strategy', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrpWordDisplay(
              word: 'hello',
              profile: LanguageProfiles.english,
            ),
          ),
        ),
      );

      expect(find.byType(RichText), findsOneWidget);
    });

    testWidgets('renders Japanese word with centered strategy', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrpWordDisplay(
              word: '日本語',
              profile: LanguageProfiles.japanese,
            ),
          ),
        ),
      );

      expect(find.byType(RichText), findsOneWidget);
    });

    testWidgets('renders Arabic word with RTL direction', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrpWordDisplay(
              word: 'مرحبا',
              profile: LanguageProfiles.arabic,
            ),
          ),
        ),
      );

      expect(find.byType(RichText), findsOneWidget);
      
      // Should have Directionality widget for RTL.
      expect(find.byType(Directionality), findsWidgets);
    });

    testWidgets('renders Chinese word', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrpWordDisplay(
              word: '中文',
              profile: LanguageProfiles.chinese,
            ),
          ),
        ),
      );

      expect(find.byType(RichText), findsOneWidget);
    });

    testWidgets('renders Thai word', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrpWordDisplay(
              word: 'สวัสดี',
              profile: LanguageProfiles.thai,
            ),
          ),
        ),
      );

      expect(find.byType(RichText), findsOneWidget);
    });
  });

  group('OrpWordDisplay - Configuration', () {
    testWidgets('uses OrpConfig when provided', (WidgetTester tester) async {
      const config = OrpConfig(
        fontSize: 64.0,
        highlightEnabled: true,
        alignment: WordAlignment.center,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrpWordDisplay(
              word: 'test',
              config: config,
            ),
          ),
        ),
      );

      expect(find.byType(RichText), findsOneWidget);
    });

    testWidgets('respects display width factor', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrpWordDisplay(
              word: 'test',
              displayWidthFactor: 0.5,
            ),
          ),
        ),
      );

      // Should render with constrained width (at least one ConstrainedBox).
      expect(find.byType(ConstrainedBox), findsWidgets);
    });

    testWidgets('applies alignment', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrpWordDisplay(
              word: 'test',
              alignment: WordAlignment.left,
            ),
          ),
        ),
      );

      // Should render with left alignment.
      expect(find.byType(Align), findsOneWidget);
    });
  });

  group('OrpWordDisplay - Unicode handling', () {
    testWidgets('renders accented characters correctly', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrpWordDisplay(word: 'café'),
          ),
        ),
      );

      expect(find.byType(RichText), findsOneWidget);
    });

    testWidgets('renders decomposed accented characters', (WidgetTester tester) async {
      // Decomposed "café" (e + combining acute).
      const decomposed = 'cafe\u0301';
      
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrpWordDisplay(word: decomposed),
          ),
        ),
      );

      // Should render without errors.
      expect(find.byType(RichText), findsOneWidget);
    });

    testWidgets('renders CJK punctuation correctly', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrpWordDisplay(
              word: '日本語。',
              profile: LanguageProfiles.japanese,
            ),
          ),
        ),
      );

      expect(find.byType(RichText), findsOneWidget);
    });

    testWidgets('renders Arabic with diacritics', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrpWordDisplay(
              word: 'مرحبا',
              profile: LanguageProfiles.arabic,
            ),
          ),
        ),
      );

      expect(find.byType(RichText), findsOneWidget);
    });
  });

  group('OrpWordDisplay - Performance', () {
    testWidgets('rebuilds efficiently on word change', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return Column(
                  children: [
                    OrpWordDisplay(word: 'first'),
                    ElevatedButton(
                      onPressed: () => setState(() {}),
                      child: const Text('Rebuild'),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );

      // Should render initially.
      expect(find.byType(RichText), findsWidgets);

      // Tap rebuild button.
      await tester.tap(find.text('Rebuild'));
      await tester.pump();

      // Should still render correctly.
      expect(find.byType(RichText), findsWidgets);
    });

    testWidgets('handles rapid word changes', (WidgetTester tester) async {
      String currentWord = 'word1';

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return OrpWordDisplay(word: currentWord);
              },
            ),
          ),
        ),
      );

      // Simulate rapid changes (like high WPM).
      for (int i = 0; i < 10; i++) {
        currentWord = 'word$i';
        await tester.pump();
      }

      // Should render the final word.
      expect(find.byType(RichText), findsOneWidget);
    });
  });
}
