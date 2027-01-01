import 'dart:typed_data';

/// Represents a parsed EPUB book with metadata and content.
class EpubBook {
  const EpubBook({
    required this.title,
    required this.author,
    this.language,
    this.coverImageBytes,
    required this.chapters,
  });

  /// Book title, or null if the book does not name one
  final String? title;

  /// Author name(s), or null if the book does not name any
  final String? author;

  /// BCP-47 language tag declared by the book (optional)
  final String? language;

  /// Cover image bytes (optional)
  final Uint8List? coverImageBytes;

  /// List of chapters in reading order
  final List<EpubChapter> chapters;

  @override
  String toString() =>
      'EpubBook(title: $title, author: $author, chapters: ${chapters.length})';
}

/// Represents a single chapter in an EPUB book.
class EpubChapter {
  const EpubChapter({
    required this.title,
    required this.contentFileName,
    this.htmlContent,
  });

  /// Chapter title, or null if the book does not name one
  final String? title;

  /// Filename of the HTML content within the EPUB
  final String contentFileName;

  /// HTML content of the chapter (may be null if not loaded)
  final String? htmlContent;

  /// Whether this is a cover page rather than something to read.
  ///
  /// Only whole titles count, so that chapters such as "The Discovery" or
  /// "Undercover" are not mistaken for a cover.
  bool get isCover {
    final name = title?.trim().toLowerCase() ?? '';
    final fileName = contentFileName.split('/').last.toLowerCase();

    return _coverTitle.hasMatch(name) ||
        fileName.startsWith('cov') ||
        // Generic wrapper pages used by some converters, e.g. "wrap0000".
        (name.startsWith('wrap') && name.length <= 10);
  }

  static final _coverTitle =
      RegExp(r'^(front |book )?cover( (page|art|image))?$');

  @override
  String toString() => 'EpubChapter(title: $title, file: $contentFileName)';
}
