import 'package:drift/drift.dart';

/// Bookmarks table - stores user-created bookmarks for quick navigation.
class Bookmarks extends Table {
  /// Unique identifier for the bookmark (UUID)
  TextColumn get id => text()();
  
  /// Book ID (foreign key to Books table)
  TextColumn get bookId => text()();
  
  /// Chapter index where the bookmark is located
  IntColumn get chapterIndex => integer()();
  
  /// Word index within the chapter
  IntColumn get wordIndex => integer()();
  
  /// Optional description or note added by the user
  TextColumn get description => text().nullable()();
  
  /// When the bookmark was created
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  
  @override
  Set<Column> get primaryKey => {id};
}
