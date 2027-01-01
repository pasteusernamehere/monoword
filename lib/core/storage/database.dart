import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import 'dart:io';

part 'database.g.dart';

/// Books table: Stores metadata and storage keys for imported EPUBs
class Books extends Table {
  IntColumn get id => integer().autoIncrement()();
  /// Empty if the book does not name one, so that the screens can say so in
  /// the user's language.
  TextColumn get title => text()();
  TextColumn get author => text().nullable()();
  TextColumn get storageKey => text().withLength(min: 1)();

  /// SHA-256 of the file, so that the same file is not added twice.
  TextColumn get contentHash => text().unique()();
  BlobColumn get coverImageBytes => blob().nullable()();
  DateTimeColumn get importedAt => dateTime().withDefault(currentDate)();
}

/// ReadingProgress table: Tracks position in each book
class ReadingProgress extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get bookId =>
      integer().unique().references(Books, #id, onDelete: KeyAction.cascade)();
  IntColumn get chapterIndex => integer().withDefault(Constant(0))();
  IntColumn get wordIndex => integer().withDefault(Constant(0))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDate)();

  /// Share of the book that has been read (0 to 100).
  RealColumn get percent => real().withDefault(Constant(0))();
}

/// Bookmarks table: Stores saved positions
class Bookmarks extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get bookId =>
      integer().references(Books, #id, onDelete: KeyAction.cascade)();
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

  /// Create an in-memory database for testing.
  AppDatabase.forTesting() : super(NativeDatabase.memory());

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
  Future<Book?> getBookByContentHash(String hash) =>
      (select(books)..where((t) => t.contentHash.equals(hash)))
          .getSingleOrNull();
  Future<int> insertBook(BooksCompanion book) => into(books).insert(book);
  
  /// Deletes a book, and with it its progress and bookmarks.
  Future<void> deleteBook(int id) =>
      (delete(books)..where((t) => t.id.equals(id))).go();

  // Progress
  Future<ReadingProgressData?> getProgress(int bookId) =>
      (select(readingProgress)..where((t) => t.bookId.equals(bookId)))
          .getSingleOrNull();

  /// Saves the position in a book in place of the last one. Does nothing if the
  /// book is gone, since the reader may save just after it was deleted.
  Future<void> saveProgress(ReadingProgressCompanion progress) =>
      transaction(() async {
        final book = selectOnly(books)
          ..addColumns([books.id])
          ..where(books.id.equals(progress.bookId.value));
        if (await book.getSingleOrNull() == null) return;

        await into(readingProgress).insert(
          progress,
          onConflict: DoUpdate(
            (_) => progress,
            target: [readingProgress.bookId],
          ),
        );
      });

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
  MigrationStrategy get migration => MigrationStrategy(
        // SQLite ignores foreign keys unless each connection asks for them.
        beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
      );

  @override
  int get schemaVersion => 1;
}
