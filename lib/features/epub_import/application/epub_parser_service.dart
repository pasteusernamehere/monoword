import 'dart:developer' as developer;
import 'dart:typed_data';

import 'package:epub_pro/epub_pro.dart' as epub;

import '../../../core/models/epub_book.dart' as models;

/// Parses EPUB files into metadata, chapter references and chapter content.
class EpubParserService {
  /// Reads the metadata, cover and chapter list of an EPUB.
  ///
  /// Chapter content is not loaded; use [loadChapterContent] when a chapter is
  /// opened, so that large books stay cheap to open.
  Future<models.EpubBook> parse(Uint8List bytes) async {
    try {
      final book = await epub.EpubReader.openBook(bytes);
      final languages = book.schema?.package?.metadata?.languages ?? const [];

      return models.EpubBook(
        title: _orDefault(book.title, 'Unknown Title'),
        author: _orDefault(book.author, 'Unknown Author'),
        language: languages.firstOrNull,
        coverImageBytes: await _readCover(book),
        chapters: _flatten(book.getChapters())
            .map(
              (chapter) => models.EpubChapter(
                title: chapter.title ?? 'Chapter',
                contentFileName: chapter.contentFileName ?? '',
              ),
            )
            .toList(),
      );
    } catch (e) {
      throw FormatException('Failed to parse EPUB file: $e');
    }
  }

  /// Loads the HTML of the chapter stored in [contentFileName].
  ///
  /// Returns null when the book has no such chapter.
  Future<String?> loadChapterContent(
    Uint8List epubBytes,
    String contentFileName,
  ) async {
    final book = await epub.EpubReader.openBook(epubBytes);
    for (final chapter in _flatten(book.getChapters())) {
      if (chapter.contentFileName == contentFileName) {
        return chapter.readHtmlContent();
      }
    }
    return null;
  }

  /// Chapters and their sub-chapters in reading order.
  Iterable<epub.EpubChapterRef> _flatten(
    List<epub.EpubChapterRef> chapters,
  ) sync* {
    for (final chapter in chapters) {
      yield chapter;
      yield* _flatten(chapter.subChapters);
    }
  }

  /// The image named like a cover, or else the first image in the book.
  ///
  /// A broken cover must not prevent the book from being read.
  Future<Uint8List?> _readCover(epub.EpubBookRef book) async {
    try {
      final images = book.content?.images ?? const {};
      if (images.isEmpty) return null;

      final cover = images.entries
              .where((image) => image.key.toLowerCase().contains('cover'))
              .firstOrNull ??
          images.entries.first;
      return Uint8List.fromList(await cover.value.readContent());
    } catch (e) {
      developer.log('Could not read cover', name: 'EpubParserService', error: e);
      return null;
    }
  }

  String _orDefault(String? value, String fallback) =>
      value == null || value.trim().isEmpty ? fallback : value;
}
