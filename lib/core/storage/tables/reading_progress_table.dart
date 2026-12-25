import 'package:drift/drift.dart';

/// Reading progress table - tracks current position in each book.
class ReadingProgress extends Table {
  /// Book ID (foreign key to Books table)
  TextColumn get bookId => text()();
  
  /// Current chapter index (0-based)
  IntColumn get chapterIndex => integer().withDefault(const Constant(0))();
  
  /// Current word index within the chapter (0-based)
  IntColumn get wordIndex => integer().withDefault(const Constant(0))();
  
  /// CFI (Canonical Fragment Identifier) for precise position tracking
  /// Used by epub_pro for accurate position restoration
  TextColumn get cfi => text().nullable()();
  
  /// When the progress was last updated
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  
  @override
  Set<Column> get primaryKey => {bookId};
}
