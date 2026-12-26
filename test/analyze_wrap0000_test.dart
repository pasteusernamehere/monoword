import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:rsvp_reader/features/epub_import/application/epub_parser_service.dart';

// ignore_for_file: avoid_print

void main() {
  test('Analyze wrap0000 chapter content', () async {
    final file = File('test/fixtures/epubs/alice_in_wonderland.epub');
    final bytes = await file.readAsBytes();
    
    final parser = EpubParserService();
    final book = await parser.parse(bytes);
    
    print('\n=== ANALYZING WRAP0000 CHAPTER ===');
    print('Book: ${book.title}');
    print('Total chapters: ${book.chapters.length}');
    
    // Find the wrap0000 chapter
    for (int i = 0; i < book.chapters.length; i++) {
      final ch = book.chapters[i];
      if (ch.contentFileName.contains('wrap0000')) {
        print('\nFound wrap0000 at index $i:');
        print('  Title: ${ch.title}');
        print('  Filename: ${ch.contentFileName}');
        print('  HTML content length: ${ch.htmlContent?.length ?? 0}');
        
        // Try to load the content manually
        final htmlContent = await parser.loadChapterContent(bytes, ch.contentFileName);
        print('  Loaded HTML content length: ${htmlContent?.length ?? 0}');
        if (htmlContent != null && htmlContent.isNotEmpty) {
          print('  Content preview: ${htmlContent.substring(0, htmlContent.length.clamp(0, 200))}');
        }
        break;
      }
    }
    
    // Also check what the first few chapters are
    print('\n=== FIRST 5 CHAPTERS ===');
    for (int i = 0; i < 5 && i < book.chapters.length; i++) {
      final ch = book.chapters[i];
      print('$i: ${ch.title} (${ch.contentFileName})');
      
      // Try to load content
      final htmlContent = await parser.loadChapterContent(bytes, ch.contentFileName);
      print('   Content length: ${htmlContent?.length ?? 0}');
    }
  });
}