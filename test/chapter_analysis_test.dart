import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:rsvp_reader/features/epub_import/application/epub_parser_service.dart';

// ignore_for_file: avoid_print

void main() {
  test('Check chapter titles in The Suspect EPUB', () async {
    // Copy the file from emulator to test location
    final source = File('/tmp/opencode/The Suspect - Michael Robotham.epub');
    
    if (!await source.exists()) {
      print('Test file not found, skipping');
      return;
    }
    
    final bytes = await source.readAsBytes();
    final parser = EpubParserService();
    final book = await parser.parse(bytes);
    
    print('\n=== CHAPTER ANALYSIS ===');
    print('Book: ${book.title}');
    print('Total chapters: ${book.chapters.length}');
    print('\nFirst 10 chapters:');
    
    for (int i = 0; i < 10 && i < book.chapters.length; i++) {
      final ch = book.chapters[i];
      final title = ch.title ?? 'NO TITLE';
      final fileName = ch.contentFileName;
      print('$i: "$title" ($fileName)');
      
      // Check if this would be detected as a cover
      final lowerTitle = title.toLowerCase();
      final isCover = lowerTitle.contains('cover') || 
                      lowerTitle == 'cover' ||
                      lowerTitle.contains('front cover') ||
                      fileName.toLowerCase().contains('cov');
      
      if (isCover) {
        print('   ^^^ DETECTED AS COVER ^^^');
      }
    }
  });
}