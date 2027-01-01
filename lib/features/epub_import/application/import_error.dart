/// Why a book could not be imported. The screens put it into words.
sealed class ImportError {
  const ImportError();
}

/// The picked file could not be read.
final class FileUnreadable extends ImportError {
  const FileUnreadable();
}

/// The file is not an EPUB that the app can open.
final class InvalidBook extends ImportError {
  const InvalidBook();
}

/// The book is fine, but storing it failed.
final class BookNotSaved extends ImportError {
  const BookNotSaved();
}

/// The same file has been imported before.
final class AlreadyInLibrary extends ImportError {
  const AlreadyInLibrary(this.title);

  /// Empty if the book does not name one.
  final String title;
}

/// Something other than an EPUB was shared.
final class SharedFileNotEpub extends ImportError {
  const SharedFileNotEpub();
}

/// Several files were shared at once.
final class MultipleFilesShared extends ImportError {
  const MultipleFilesShared(this.count);

  final int count;
}

/// The shared file could not be read.
final class SharedFileUnreadable extends ImportError {
  const SharedFileUnreadable();
}
