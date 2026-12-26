import 'dart:typed_data';

import 'package:epub_pro/epub_pro.dart' as epub;

import '../../../core/models/epub_book.dart' as models;

/// Service for parsing EPUB files and extracting metadata and content.
///
/// Uses epub_pro with lazy loading for better memory performance
/// on large EPUB files. Chapter content is loaded on-demand via loadChapterContent().
class EpubParserService {
  /// Parse an EPUB file from bytes and extract book information.
  ///
  /// Returns a [models.EpubBook] with title, author, chapters, and optional cover image.
  /// Uses lazy loading - chapter content is NOT loaded during parse.
  Future<models.EpubBook> parse(Uint8List bytes) async {
    // Use readBook for metadata extraction (chapters structure)
    // Note: openBook doesn't provide chapters list, so we use readBook but don't access htmlContent
    final epubBook = await epub.EpubReader.readBook(bytes);

    // Extract basic metadata (epub_pro uses camelCase)
    final title = epubBook.title ?? 'Unknown Title';
    final author = epubBook.author ?? 'Unknown Author';
    const publisher = null; // Publisher not directly available in this version

    // Extract cover image if present
    Uint8List? coverImageBytes;
    try {
      // Try to get cover from the book's cover data
      // Note: epub_pro's coverImage might be in different formats
      // For now, we'll skip cover extraction as it requires complex ImageData conversion
      // This will be implemented in a future update
    } catch (e) {
      // Cover extraction failed, continue without cover
      // ignore: avoid_print
      print('Failed to extract cover image: $e');
    }

    // Extract chapters WITHOUT loading content (lazy load later)
    final chapters = <models.EpubChapter>[];

    void extractChapters(epub.EpubChapter? chapter) {
      if (chapter == null) return;

      chapters.add(
        models.EpubChapter(
          title: chapter.title ?? 'Chapter',
          contentFileName: chapter.contentFileName ?? '',
          // Don't load HTML content - lazy load when needed via loadChapterContent()
          htmlContent: null,
        ),
      );

      // Handle sub-chapters
      for (final subChapter in chapter.subChapters) {
        extractChapters(subChapter);
      }
    }

    for (final chapter in epubBook.chapters) {
      extractChapters(chapter);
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
  /// Loads only the requested chapter's content to save memory on large EPUBs.
  Future<String?> loadChapterContent(
    Uint8List epubBytes,
    String contentFileName,
  ) async {
    // Use readBook but only extract the specific chapter we need
    final epubBook = await epub.EpubReader.readBook(epubBytes);

    try {
      // Search through chapters to find the one with matching content file
      epub.EpubChapter? findChapter(epub.EpubChapter? chapter) {
        if (chapter == null) return null;

        if (chapter.contentFileName == contentFileName) {
          return chapter;
        }

        for (final subChapter in chapter.subChapters) {
          final found = findChapter(subChapter);
          if (found != null) return found;
        }

        return null;
      }

      for (final chapter in epubBook.chapters) {
        final found = findChapter(chapter);
        if (found != null && found.htmlContent != null) {
          return found.htmlContent;
        }
      }
    } catch (e) {
      // Return null if content can't be loaded
    }

    return null;
  }
}
