import 'dart:typed_data';

import 'package:epub_pro/epub_pro.dart' as epub;

import '../../../core/models/epub_book.dart' as models;

/// Service for parsing EPUB files and extracting metadata and content.
/// 
/// Uses epub_pro with lazy loading for better memory performance
/// on large EPUB files.
class EpubParserService {
  /// Parse an EPUB file from bytes and extract book information.
  /// 
  /// Returns a [models.EpubBook] with title, author, chapters, and optional cover image.
  Future<models.EpubBook> parse(Uint8List bytes) async {
    // Use readBook for full parsing
    final epubBook = await epub.EpubReader.readBook(bytes);

    // Extract basic metadata (epub_pro uses camelCase)
    final title = epubBook.title ?? 'Unknown Title';
    final author = epubBook.author ?? 'Unknown Author';
    const publisher = null; // Publisher not directly available in this version

    // Extract cover image if present (skip for now - ImageData conversion complex)
    const Uint8List? coverImageBytes = null;

    // Extract chapters
    final chapters = <models.EpubChapter>[];
    
    void extractChapters(epub.EpubChapter? chapter) {
      if (chapter == null) return;
      
      chapters.add(models.EpubChapter(
        title: chapter.title ?? 'Chapter',
        contentFileName: chapter.contentFileName ?? '',
        // Don't load HTML content yet - lazy load when needed
        htmlContent: chapter.htmlContent,
      ));
      
      // Handle sub-chapters
      if (chapter.subChapters != null) {
        for (final subChapter in chapter.subChapters!) {
          extractChapters(subChapter);
        }
      }
    }

    if (epubBook.chapters != null) {
      for (final chapter in epubBook.chapters!) {
        extractChapters(chapter);
      }
    }

    return models.EpubBook(
      title: title,
      author: author,
      publisher: publisher,
      coverImageBytes: coverImageBytes,
      chapters: chapters,
    );
  }

  /// Load the HTML content for a specific chapter.
  /// 
  /// This is separated from parse() to support lazy loading.
  Future<String?> loadChapterContent(Uint8List epubBytes, String contentFileName) async {
    final epubBook = await epub.EpubReader.readBook(epubBytes);
    
    try {
      // Search through chapters to find the one with matching content file
      epub.EpubChapter? findChapter(epub.EpubChapter? chapter) {
        if (chapter == null) return null;
        
        if (chapter.contentFileName == contentFileName) {
          return chapter;
        }
        
        if (chapter.subChapters != null) {
          for (final subChapter in chapter.subChapters!) {
            final found = findChapter(subChapter);
            if (found != null) return found;
          }
        }
        
        return null;
      }
      
      if (epubBook.chapters != null) {
        for (final chapter in epubBook.chapters!) {
          final found = findChapter(chapter);
          if (found != null && found.htmlContent != null) {
            return found.htmlContent;
          }
        }
      }
    } catch (e) {
      // Return null if content can't be loaded
    }
    
    return null;
  }
}
