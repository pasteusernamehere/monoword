/// Why a book could not be opened. The reader puts it into words.
enum BookOpenError implements Exception { notInLibrary, fileMissing, unreadable }
