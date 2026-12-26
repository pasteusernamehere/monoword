import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:rsvp_reader/features/epub_import/application/epub_parser_service.dart';

// ignore_for_file: avoid_print

void main() {
  test('Analyze Alice chapters', () async {
    final file = File('test/fixtures/epubs/alice_in_wonderland.epub');
    final bytes = await file.readAsBytes();
    
    final parser = EpubParserService();
    final book = await parser.parse(bytes);
    
    print('\n=== ALICE IN WONDERLAND CHAPTERS ===');
    print('Book: ${book.title}');
    print('Total chapters: ${book.chapters.length}');
    
    for (int i = 0; i < min(5, book.chapters.length); i++) {
      final ch = book.chapters[i];
      print('\n$i: ${ch.title}');
      print('   Filename: ${ch.contentFileName}');
      
      // Check if it would be detected as front matter
      final title = ch.title?.toLowerCase() ?? '';
      final fileName = ch.contentFileName.toLowerCase();
      
      final isCover = title.contains('cover') || 
                     title == 'cover' ||
                     title.contains('front cover') ||
                     fileName.contains('cov') ||
                     (title.startsWith('wrap') && title.length <= 10);
      
      final isTOC = title.contains('table of contents') || 
                   title.contains('contents') ||
                   fileName.contains('toc');
      
      final isOtherFrontMatter = title.contains('title page') ||
                                title.contains('copyright') ||
                                title.contains('dedication') ||
                                title.contains('acknowledg') ||
                                title.contains('epigraph') ||
                                title.contains('foreword') ||
                                title.contains('preface') ||
                                fileName.contains('_tp_') ||
                                fileName.contains('_cop_') ||
                                fileName.contains('_ded_') ||
                                fileName.contains('_ack_') ||
                                fileName.contains('_epi_');
      
      print('   Is cover: $isCover');
      print('   Is TOC: $isTOC');
      print('   Is other front matter: $isOtherFrontMatter');
      print('   Would skip: ${isCover || isTOC || isOtherFrontMatter}');
    }
  });
}

int min(int a, int b) => a < b ? a : b;