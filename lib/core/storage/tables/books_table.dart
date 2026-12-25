import 'package:drift/drift.dart';

/// Books table - stores imported EPUB books and their metadata.
class Books extends Table {
  /// Unique identifier for the book (UUID or hash)
  TextColumn get id => text()();
  
  /// Book title extracted from EPUB metadata
  TextColumn get title => text()();
  
  /// Author name(s) from EPUB metadata
  TextColumn get author => text().nullable()();
  
  /// Publisher from EPUB metadata
  TextColumn get publisher => text().nullable()();
  
  /// Path to the EPUB file in app-managed storage
  TextColumn get filePath => text()();
  
  /// Path to the cover image in app-managed storage (if available)
  TextColumn get coverImagePath => text().nullable()();
  
  /// When the book was imported
  DateTimeColumn get importedAt => dateTime().withDefault(currentDateAndTime)();
  
  /// When the book was last opened for reading
  DateTimeColumn get lastOpenedAt => dateTime().nullable()();
  
  @override
  Set<Column> get primaryKey => {id};
}
