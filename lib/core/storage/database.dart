import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import 'dart:io';

part 'database.g.dart';

/// Books table: Stores metadata and storage keys for imported EPUBs
class Books extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withLength(min: 1)();
  TextColumn get author => text().nullable()();
  TextColumn get storageKey => text().withLength(min: 1)();
  TextColumn get coverImagePath => text().nullable()();
  BlobColumn get coverImageBytes => blob().nullable()(); // Store cover image directly in DB for instant loading
  DateTimeColumn get importedAt => dateTime().withDefault(currentDate)();
}

/// ReadingProgress table: Tracks position in each book
class ReadingProgress extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get bookId => integer().references(Books, #id)();
  IntColumn get chapterIndex => integer().withDefault(Constant(0))();
  IntColumn get wordIndex => integer().withDefault(Constant(0))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDate)();
}

/// Bookmarks table: Stores saved positions
class Bookmarks extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get bookId => integer().references(Books, #id)();
  IntColumn get chapterIndex => integer()();
  IntColumn get wordIndex => integer()();
  TextColumn get description => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDate)();
}

/// ReadingSessions table: Tracks reading sessions for statistics
class ReadingSessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get bookId => integer().references(Books, #id)();
  DateTimeColumn get startTime => dateTime()();
  DateTimeColumn get endTime => dateTime()();
  IntColumn get wordsPresented => integer()();
  RealColumn get averageWpm => real()();
}

/// Settings table: Key-value store for user preferences
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  @override
  Set<Column> get primaryKey => {key};
}

/// Main application database using Drift (SQLite).
@DriftDatabase(
  tables: [Books, ReadingProgress, Bookmarks, ReadingSessions, Settings],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase()
    : super(
        LazyDatabase(() async {
          final dbFolder = await getApplicationDocumentsDirectory();
          final file = File(p.join(dbFolder.path, 'db.sqlite'));
          return NativeDatabase(file);
        }),
      );

  /// Create an in-memory database for testing.
  AppDatabase.forTesting() : super(NativeDatabase.memory());

  // --- DAOs / Accessors ---

  // Books
  Future<List<Book>> getAllBooks() => select(books).get();
  Future<Book?> getBook(int id) => (select(books)..where((t) => t.id.equals(id))).getSingleOrNull();
  Future<int> insertBook(BooksCompanion book) => into(books).insert(book);
  
  Future<void> deleteBook(int id) async {
    await transaction(() async {
      // Delete related progress, bookmarks, and sessions first (foreign key constraints)
      await (delete(readingProgress)..where((t) => t.bookId.equals(id))).go();
      await (delete(bookmarks)..where((t) => t.bookId.equals(id))).go();
      await (delete(readingSessions)..where((t) => t.bookId.equals(id))).go();
      
      // Delete the book
      await (delete(books)..where((t) => t.id.equals(id))).go();
    });
  }

  // Progress
  Future<ReadingProgressData?> getProgress(int bookId) async {
    final result = await (select(readingProgress)
          ..where((t) => t.bookId.equals(bookId))
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)])
          ..limit(1))
        .getSingleOrNull();
    return result;
  }
  
  Future<int> saveProgress(ReadingProgressCompanion progress) async {
    return await transaction(() async {
      // Delete any existing progress for this book to ensure only one entry per book
      await (delete(readingProgress)..where((t) => t.bookId.equals(progress.bookId.value))).go();
      
      // Insert the new progress
      return into(readingProgress).insert(progress);
    });
  }

  // Bookmarks
  Future<List<Bookmark>> getBookmarks(int bookId) =>
      (select(bookmarks)..where((t) => t.bookId.equals(bookId))).get();
  Future<int> addBookmark(BookmarksCompanion bookmark) =>
      into(bookmarks).insert(bookmark);
  Future<void> updateBookmarkDescription(int id, String? description) =>
      (update(bookmarks)..where((t) => t.id.equals(id)))
          .write(BookmarksCompanion(description: Value(description)));
  Future<void> deleteBookmark(int id) =>
      (delete(bookmarks)..where((t) => t.id.equals(id))).go();

  // Sessions
  Future<int> recordSession(ReadingSessionsCompanion session) =>
      into(readingSessions).insert(session);
  Future<List<ReadingSession>> getSessions() => select(readingSessions).get();

  // Settings
  Future<String?> getSetting(String key) async {
    final setting = await (select(
      settings,
    )..where((t) => t.key.equals(key))).getSingleOrNull();
    return setting?.value;
  }

  Future<void> setSetting(String key, String value) => into(settings).insert(
    SettingsCompanion(key: Value(key), value: Value(value)),
    mode: InsertMode.insertOrReplace,
  );

  @override
  int get schemaVersion => 1;

  Future<void> closeDatabase() async {
    await close();
  }
}
