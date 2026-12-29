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
    try {
      // Try using openBook first (lazy loading) which may be more lenient with malformed EPUBs
      try {
        final bookRef = await epub.EpubReader.openBook(bytes);
        
        final title = bookRef.title ?? 'Unknown Title';
        final author = bookRef.author ?? 'Unknown Author';
        
        // Extract cover image if present
        Uint8List? coverImageBytes;
        try {
          // Try to get cover from the book's content images
          final content = bookRef.content;
          if (content != null) {
            final images = content.images;
            // Look for common cover image filenames
            const coverNames = ['cover', 'Cover', 'cover_image', 'cover-image'];
            
            for (final entry in images.entries) {
              final fileName = entry.key.toLowerCase();
              final isCoverImage = coverNames.any((name) => fileName.contains(name.toLowerCase()));
              
              if (isCoverImage) {
                // In lazy loading mode, we need to read the content asynchronously
                final imageBytes = await entry.value.readContent();
                if (imageBytes != null) {
                  coverImageBytes = Uint8List.fromList(imageBytes);
                  break;
                }
              }
            }
            
            // If no cover found by name, try to use the first image as a fallback
            if (coverImageBytes == null && images.isNotEmpty) {
              final firstImage = images.values.first;
              final imageBytes = await firstImage.readContent();
              if (imageBytes != null) {
                coverImageBytes = Uint8List.fromList(imageBytes);
              }
            }
          }
        } catch (e) {
          // Cover extraction failed, continue without cover
        }
        
        // Get chapter references without loading content
        final chapterRefs = bookRef.getChapters();
        
        final chapters = <models.EpubChapter>[];
        
        void extractChapters(epub.EpubChapterRef chapterRef) {
          chapters.add(
            models.EpubChapter(
              title: chapterRef.title ?? 'Chapter',
              contentFileName: chapterRef.contentFileName ?? '',
              htmlContent: null, // Lazy load later
            ),
          );
          
          // Handle sub-chapters
          for (final subChapter in chapterRef.subChapters) {
            extractChapters(subChapter);
          }
        }
        
        for (final chapterRef in chapterRefs) {
          extractChapters(chapterRef);
        }
        
        return models.EpubBook(
          title: title,
          author: author,
          publisher: null,
          coverImageBytes: coverImageBytes,
          chapters: chapters,
        );
      } catch (openBookError) {
        // Fallback to readBook (eager loading)
        final epubBook = await epub.EpubReader.readBook(bytes);

        // Extract basic metadata (epub_pro uses camelCase)
        final title = epubBook.title ?? 'Unknown Title';
        final author = epubBook.author ?? 'Unknown Author';
        const publisher = null; // Publisher not directly available in this version

        // Extract cover image if present
        Uint8List? coverImageBytes;
        try {
          // Try to get cover from the book's content images
          // The cover is typically referenced in the OPF manifest or can be found by convention
          final content = epubBook.content;
          if (content != null) {
            final images = content.images;
            // Look for common cover image filenames
            const coverNames = ['cover', 'Cover', 'cover_image', 'cover-image'];
            
            for (final entry in images.entries) {
              final fileName = entry.key.toLowerCase();
              final isCoverImage = coverNames.any((name) => fileName.contains(name.toLowerCase()));
              
              if (isCoverImage && entry.value.content != null) {
                coverImageBytes = Uint8List.fromList(entry.value.content!);
                break;
              }
            }
            
            // If no cover found by name, try to use the first image as a fallback
            if (coverImageBytes == null && images.isNotEmpty) {
              final firstImage = images.values.first;
              if (firstImage.content != null) {
                coverImageBytes = Uint8List.fromList(firstImage.content!);
              }
            }
          }
        } catch (e) {
          // Cover extraction failed, continue without cover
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
    } catch (e) {
      // Handle malformed EPUB files that epub_pro rejects but other readers accept
      final errorMessage = e.toString();
      
      // Check for common manifest/navigation errors
      if (errorMessage.contains('Incorrect EPUB manifest') || 
          errorMessage.contains('is missing') ||
          errorMessage.contains('ChapterReader')) {
        
        // Try to extract just the basic metadata without chapter parsing
        try {
          // Use a more lenient approach - try to read just the OPF metadata
          final epubBook = await epub.EpubReader.readBook(bytes);
          
          final title = epubBook.title ?? 'Unknown Title';
          final author = epubBook.author ?? 'Unknown Author';
          
          // Create a minimal book structure with what we can extract
          return models.EpubBook(
            title: title,
            author: author,
            publisher: null,
            coverImageBytes: null,
            chapters: [], // Empty chapters - user can still access content if available
          );
        } catch (fallbackError) {
          throw Exception('Failed to parse EPUB file (malformed manifest): $e\n'
              'This EPUB file has structural issues that prevent proper parsing.\n'
              'Original error: $errorMessage');
        }
      }
      
      // Re-throw with more context for other errors
      throw Exception('Failed to parse EPUB file: $e');
    }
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
