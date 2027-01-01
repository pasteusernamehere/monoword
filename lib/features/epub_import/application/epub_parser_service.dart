import 'dart:developer' as developer;
import 'dart:typed_data';

import 'package:epub_pro/epub_pro.dart' as epub;

import '../../../core/models/epub_book.dart' as models;
import '../../../core/services/html_to_text.dart';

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
        title: _orNull(book.title),
        author: _orNull(book.author),
        language: languages.firstOrNull,
        coverImageBytes: await _readCover(book),
        chapters: [
          for (final chapter in await _withoutCover(book))
            models.EpubChapter(
              title: _title(chapter),
              contentFileName: chapter.contentFileName ?? '',
            ),
        ],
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

  /// The chapters from the first one with text on.
  ///
  /// The pages before it hold only the cover or other pictures. Many books do
  /// not list them in their contents, but the package adds every page. Pictures
  /// further on stay: finding them would mean reading the whole book.
  Future<List<epub.EpubChapterRef>> _withoutCover(epub.EpubBookRef book) async {
    final chapters = _flatten(book.getChapters()).toList();
    for (final (index, chapter) in chapters.indexed) {
      if (await _mayHaveText(chapter)) return chapters.sublist(index);
    }
    return chapters;
  }

  /// A page that cannot be read counts as text, so that it is not hidden.
  Future<bool> _mayHaveText(epub.EpubChapterRef chapter) async {
    try {
      return htmlToText(await chapter.readHtmlContent()).trim().isNotEmpty;
    } catch (e) {
      developer.log(
        'Could not read ${chapter.contentFileName}',
        name: 'EpubParserService',
        error: e,
      );
      return true;
    }
  }

  /// The title of a chapter, or null if the package made it from the file name.
  String? _title(epub.EpubChapterRef chapter) {
    final fileName = chapter.contentFileName ?? '';
    final withoutExtension = fileName.replaceAll(RegExp(r'\.[^.]+$'), '');
    return chapter.title == withoutExtension ? null : _orNull(chapter.title);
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

  String? _orNull(String? value) =>
      value == null || value.trim().isEmpty ? null : value;
}
