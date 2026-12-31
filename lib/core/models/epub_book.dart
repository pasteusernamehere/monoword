import 'dart:typed_data';

/// Represents a parsed EPUB book with metadata and content.
class EpubBook {
  const EpubBook({
    required this.title,
    required this.author,
    this.publisher,
    this.language,
    this.coverImageBytes,
    required this.chapters,
  });

  /// Book title
  final String title;

  /// Author name(s)
  final String author;

  /// Publisher (optional)
  final String? publisher;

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

  /// Chapter title
  final String? title;

  /// Filename of the HTML content within the EPUB
  final String contentFileName;

  /// HTML content of the chapter (may be null if not loaded)
  final String? htmlContent;

  @override
  String toString() => 'EpubChapter(title: $title, file: $contentFileName)';
}
