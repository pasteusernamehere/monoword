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
  BlobColumn get coverImageBytes => blob().nullable()();
  DateTimeColumn get importedAt => dateTime().withDefault(currentDate)();
}

/// ReadingProgress table: Tracks position in each book
class ReadingProgress extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get bookId => integer().references(Books, #id)();
  IntColumn get chapterIndex => integer().withDefault(Constant(0))();
  IntColumn get wordIndex => integer().withDefault(Constant(0))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDate)();

  /// Share of the book that has been read (0 to 100). Null for positions saved
  /// before version 2.
  RealColumn get percent => real().nullable()();
}

/// Bookmarks table: Stores saved positions
class Bookmarks extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get bookId => integer().references(Books, #id)();
  IntColumn get chapterIndex => integer()();
  IntColumn get wordIndex => integer()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDate)();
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
  tables: [Books, ReadingProgress, Bookmarks, Settings],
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

  /// Create a database for testing, in memory unless [executor] is given.
  AppDatabase.forTesting([QueryExecutor? executor])
    : super(executor ?? NativeDatabase.memory());

  // --- DAOs / Accessors ---

  // Books
  Future<List<Book>> getAllBooks() => select(books).get();

  /// Every book with its reading progress, if it has been opened.
  Future<List<(Book, ReadingProgressData?)>> getLibrary() async {
    final query = select(books).join([
      leftOuterJoin(readingProgress, readingProgress.bookId.equalsExp(books.id)),
    ]);
    return [
      for (final row in await query.get())
        (row.readTable(books), row.readTableOrNull(readingProgress)),
    ];
  }

  Future<Book?> getBook(int id) => (select(books)..where((t) => t.id.equals(id))).getSingleOrNull();
  Future<int> insertBook(BooksCompanion book) => into(books).insert(book);
  
  Future<void> deleteBook(int id) async {
    await transaction(() async {
      // Delete related progress and bookmarks first (foreign key constraints)
      await (delete(readingProgress)..where((t) => t.bookId.equals(id))).go();
      await (delete(bookmarks)..where((t) => t.bookId.equals(id))).go();
      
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
      (select(bookmarks)
            ..where((t) => t.bookId.equals(bookId))
            ..orderBy([
              (t) => OrderingTerm.desc(t.createdAt),
              // Times are stored in whole seconds.
              (t) => OrderingTerm.desc(t.id),
            ]))
          .get();
  Future<int> addBookmark(BookmarksCompanion bookmark) =>
      into(bookmarks).insert(bookmark);
  Future<void> deleteBookmark(int id) =>
      (delete(bookmarks)..where((t) => t.id.equals(id))).go();

  // Settings
  Future<Map<String, String>> getSettings() async => {
        for (final setting in await select(settings).get())
          setting.key: setting.value,
      };

  Future<void> saveSettings(Map<String, String> values) => batch(
        (batch) => batch.insertAllOnConflictUpdate(settings, [
          for (final MapEntry(:key, :value) in values.entries)
            SettingsCompanion.insert(key: key, value: value),
        ]),
      );

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        // Version 1 recorded reading sessions for the statistics screen.
        await m.deleteTable('reading_sessions');
        await m.addColumn(readingProgress, readingProgress.percent);
        // A copy of the cover, and a text that only repeated the position.
        await m.dropColumn(books, 'cover_image_path');
        await m.dropColumn(bookmarks, 'description');
      }
    },
  );
}
