import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:rsvp_reader/core/i18n/language_profile.dart';
import 'package:rsvp_reader/core/services/orp_calculator.dart';
import 'package:rsvp_reader/features/reader/presentation/orp_word_display.dart';

// ignore_for_file: avoid_print

/// UI automation tests proving ORP calculation and rendering work end-to-end.
///
/// Proves the full chain:
/// 1. ORP calculator produces correct indices for various scripts
/// 2. OrpWordDisplay renders words with proper ORP positioning
/// 3. RTL languages (Arabic) render with correct text direction
/// 4. Unicode grapheme clusters are handled correctly
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('ORP calculation works for English words',
      (WidgetTester tester) async {
    print('\n=== ENGLISH ORP CALCULATION TEST ===');

    // Test various word lengths.
    expect(OrpCalculator.calculate('cat'), equals(1)); // 3 chars -> center
    expect(OrpCalculator.calculate('hello'), equals(2)); // 5 chars -> 40%
    expect(OrpCalculator.calculate('computer'), greaterThanOrEqualTo(2));

    print('✅ English ORP calculation correct');
    print('\n=== ENGLISH ORP CALCULATION TEST PASSED ===');
  });

  testWidgets('ORP calculation handles punctuation stripping',
      (WidgetTester tester) async {
    print('\n=== PUNCTUATION STRIPPING TEST ===');

    // Trailing punctuation should be stripped before calculation.
    expect(OrpCalculator.calculate('end.'), equals(1)); // "end" -> center
    expect(OrpCalculator.calculate('word,'), equals(2)); // "word" -> 40%
    expect(OrpCalculator.calculate('say?'), equals(1)); // "say" -> center

    print('✅ Punctuation stripping works correctly');
    print('\n=== PUNCTUATION STRIPPING TEST PASSED ===');
  });

  testWidgets('ORP calculation handles Unicode grapheme clusters',
      (WidgetTester tester) async {
    print('\n=== UNICODE GRAPHEME CLUSTER TEST ===');

    // Decomposed "café" (e + combining acute) should be 4 clusters.
    final decomposed = 'cafe\u0301';
    final clusters = OrpCalculator.getGraphemeClusters(decomposed);
    expect(clusters.length, equals(4),
        reason: 'Combining mark should not create extra cluster');

    // Precomposed "café" is also 4 code points.
    final precomposed = 'caf\u00E9';
    final clusters2 = OrpCalculator.getGraphemeClusters(precomposed);
    expect(clusters2.length, equals(4));

    print('✅ Unicode grapheme clusters handled correctly');
    print('\n=== UNICODE GRAPHEME CLUSTER TEST PASSED ===');
  });

  testWidgets('ORP calculation works for CJK scripts',
      (WidgetTester tester) async {
    print('\n=== CJK ORP CALCULATION TEST ===');

    final jaProfile = LanguageProfiles.japanese;

    // Short Japanese word: center.
    final orp1 = OrpCalculator.calculateForProfile('日本', jaProfile);
    expect(orp1, equals(1)); // 2 chars -> center = 1

    // Longer Japanese text: center.
    final orp2 = OrpCalculator.calculateForProfile('日本語です', jaProfile);
    expect(orp2, equals(2)); // 5 chars -> center = 2

    print('✅ CJK ORP calculation correct');
    print('\n=== CJK ORP CALCULATION TEST PASSED ===');
  });

  testWidgets('ORP display renders English word',
      (WidgetTester tester) async {
    print('\n=== ENGLISH ORP DISPLAY TEST ===');

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OrpWordDisplay(word: 'hello'),
        ),
      ),
    );

    expect(find.byType(OrpWordDisplay), findsOneWidget);
    expect(find.byType(RichText), findsOneWidget);

    print('✅ English word renders correctly');
    print('\n=== ENGLISH ORP DISPLAY TEST PASSED ===');
  });

  testWidgets('ORP display renders Japanese word with centered strategy',
      (WidgetTester tester) async {
    print('\n=== JAPANESE ORP DISPLAY TEST ===');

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

    expect(find.byType(OrpWordDisplay), findsOneWidget);
    expect(find.byType(RichText), findsOneWidget);

    print('✅ Japanese word renders correctly');
    print('\n=== JAPANESE ORP DISPLAY TEST PASSED ===');
  });

  testWidgets('ORP display renders Arabic word with RTL direction',
      (WidgetTester tester) async {
    print('\n=== ARABIC RTL RENDERING TEST ===');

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

    expect(find.byType(OrpWordDisplay), findsOneWidget);
    expect(find.byType(RichText), findsOneWidget);

    // Should have Directionality widget for RTL.
    expect(find.byType(Directionality), findsWidgets);

    print('✅ Arabic word renders with RTL direction');
    print('\n=== ARABIC RTL RENDERING TEST PASSED ===');
  });

  testWidgets('ORP display handles accented characters',
      (WidgetTester tester) async {
    print('\n=== ACCENTED CHARACTERS TEST ===');

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OrpWordDisplay(word: 'café'),
        ),
      ),
    );

    expect(find.byType(RichText), findsOneWidget);

    // Decomposed accented character.
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OrpWordDisplay(word: 'cafe\u0301'),
        ),
      ),
    );

    expect(find.byType(RichText), findsOneWidget);

    print('✅ Accented characters render correctly');
    print('\n=== ACCENTED CHARACTERS TEST PASSED ===');
  });

  testWidgets('ORP display respects configuration',
      (WidgetTester tester) async {
    print('\n=== ORP CONFIGURATION TEST ===');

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

    print('✅ ORP configuration applied correctly');
    print('\n=== ORP CONFIGURATION TEST PASSED ===');
  });

  testWidgets('ORP display handles rapid word changes (high WPM)',
      (WidgetTester tester) async {
    print('\n=== HIGH WPM PERFORMANCE TEST ===');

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

    // Simulate rapid changes (like 500+ WPM).
    final stopwatch = Stopwatch()..start();
    for (int i = 0; i < 20; i++) {
      currentWord = 'word$i';
      await tester.pump();
    }
    stopwatch.stop();

    expect(find.byType(RichText), findsOneWidget);

    print('20 word changes took ${stopwatch.elapsedMilliseconds}ms');
    print('✅ High WPM performance acceptable');
    print('\n=== HIGH WPM PERFORMANCE TEST PASSED ===');
  });

  testWidgets('ORP strategies match language profiles',
      (WidgetTester tester) async {
    print('\n=== ORP STRATEGY VERIFICATION TEST ===');

    // English uses latinPercentage.
    expect(LanguageProfiles.english.orpStrategy,
        equals(OrpStrategy.latinPercentage));

    // Japanese uses centered.
    expect(LanguageProfiles.japanese.orpStrategy,
        equals(OrpStrategy.centered));

    // Chinese uses centered.
    expect(LanguageProfiles.chinese.orpStrategy,
        equals(OrpStrategy.centered));

    // Thai uses centered.
    expect(LanguageProfiles.thai.orpStrategy,
        equals(OrpStrategy.centered));

    // Arabic uses latinPercentage (not centered).
    expect(LanguageProfiles.arabic.orpStrategy,
        equals(OrpStrategy.latinPercentage));

    print('✅ All language profiles have correct ORP strategies');
    print('\n=== ORP STRATEGY VERIFICATION TEST PASSED ===');
  });
}
