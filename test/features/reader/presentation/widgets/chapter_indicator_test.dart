import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoword/core/models/epub_book.dart';
import 'package:monoword/core/services/word_tokenizer.dart';
import 'package:monoword/features/reader/application/epub_reader_controller.dart';
import 'package:monoword/features/reader/presentation/widgets/chapter_indicator.dart';

void main() {
  testWidgets('ChapterIndicator displays book title, chapter title and percentages',
      (WidgetTester tester) async {
    // Create mock book with chapters
    final chapters = [
      EpubChapter(title: 'The Beginning', contentFileName: 'ch1.html'),
      EpubChapter(title: 'The Middle', contentFileName: 'ch2.html'),
    ];

    final book = EpubBook(
      title: 'Test Book',
      author: 'Test Author',
      chapters: chapters,
    );

    final state = EpubReaderState(
      book: book,
      currentChapterIndex: 0,
      currentWordIndex: 50,
      isReading: false,
      tokenizedWords: List.generate(100, (i) => TokenizedWord(text: 'w$i', wordIndex: i)),
    );

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: ChapterIndicator(state: state, onTap: () {}),
          ),
        ),
      ),
    );

    // Verify book title is displayed at the top
    expect(find.text('Test Book'), findsOneWidget);

    // Verify chapter title is displayed
    expect(find.text('The Beginning'), findsOneWidget);

    // Verify percentages are displayed (should show ~50% for chapter)
    expect(find.textContaining('%'), findsNWidgets(2));
  });

  testWidgets('ChapterIndicator handles chapters without titles',
      (WidgetTester tester) async {
    final chapters = [
      EpubChapter(title: null, contentFileName: 'ch1.html'),
    ];

    final book = EpubBook(
      title: 'Test Book',
      author: 'Test Author',
      chapters: chapters,
    );

    final state = EpubReaderState(
      book: book,
      currentChapterIndex: 0,
      currentWordIndex: 0,
      isReading: false,
      tokenizedWords: [],
    );

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: ChapterIndicator(state: state, onTap: () {}),
          ),
        ),
      ),
    );

    // Should show fallback title
    expect(find.text('Untitled Chapter 1'), findsOneWidget);
  });

  testWidgets('ChapterIndicator is tappable', (WidgetTester tester) async {
    bool tapped = false;

    final chapters = [
      EpubChapter(title: 'Chapter 1', contentFileName: 'ch1.html'),
    ];

    final book = EpubBook(
      title: 'Test Book',
      author: 'Test Author',
      chapters: chapters,
    );

    final state = EpubReaderState(
      book: book,
      currentChapterIndex: 0,
      currentWordIndex: 0,
      isReading: false,
      tokenizedWords: [],
    );

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: ChapterIndicator(state: state, onTap: () => tapped = true),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(InkWell));
    await tester.pump();

    expect(tapped, isTrue);
  });
}
