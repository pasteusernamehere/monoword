import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoword/core/storage/database.dart';
import 'package:sqlite3/sqlite3.dart';

/// The schema shipped in version 1, copied from a real version 1 database.
const _version1 = '''
CREATE TABLE "books" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "title" TEXT NOT NULL, "author" TEXT NULL, "storage_key" TEXT NOT NULL, "cover_image_path" TEXT NULL, "cover_image_bytes" BLOB NULL, "imported_at" INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_DATE)));
CREATE TABLE "reading_progress" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "book_id" INTEGER NOT NULL REFERENCES books (id), "chapter_index" INTEGER NOT NULL DEFAULT 0, "word_index" INTEGER NOT NULL DEFAULT 0, "updated_at" INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_DATE)));
CREATE TABLE "bookmarks" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "book_id" INTEGER NOT NULL REFERENCES books (id), "chapter_index" INTEGER NOT NULL, "word_index" INTEGER NOT NULL, "description" TEXT NULL, "created_at" INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_DATE)));
CREATE TABLE "reading_sessions" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "book_id" INTEGER NOT NULL REFERENCES books (id), "start_time" INTEGER NOT NULL, "end_time" INTEGER NOT NULL, "words_presented" INTEGER NOT NULL, "average_wpm" REAL NOT NULL);
CREATE TABLE "settings" ("key" TEXT NOT NULL, "value" TEXT NOT NULL, PRIMARY KEY ("key"));
INSERT INTO books (id, title, author, storage_key, cover_image_bytes) VALUES (7, 'Moby Dick', 'Melville', 'moby.epub', x'0102');
INSERT INTO reading_progress (book_id, chapter_index, word_index) VALUES (7, 3, 42);
INSERT INTO bookmarks (book_id, chapter_index, word_index, description, created_at) VALUES (7, 2, 9, 'Whale', 1700000000);
INSERT INTO reading_sessions (book_id, start_time, end_time, words_presented, average_wpm) VALUES (7, 1, 2, 3, 4.0);
INSERT INTO settings VALUES ('defaultWpm', '450');
PRAGMA user_version = 1;
''';

Future<List<String>> _schema(AppDatabase db) async => [
      for (final row in await db
          .customSelect('SELECT name FROM sqlite_master '
              "WHERE type = 'table' AND name NOT LIKE 'sqlite_%' ORDER BY name")
          .get())
        for (final column in await db
            .customSelect('PRAGMA table_info(${row.read<String>('name')})')
            .get())
          '${row.read<String>('name')}.${column.read<String>('name')} '
              '${column.read<String>('type')} ${column.read<int>('notnull')}',
    ];

void main() {
  late File file;

  setUp(() {
    final dir = Directory.systemTemp.createTempSync();
    addTearDown(() => dir.deleteSync(recursive: true));
    file = File('${dir.path}/db.sqlite');
    sqlite3.open(file.path)
      ..execute(_version1)
      ..close();
  });

  test('upgrading version 1 keeps everything except statistics', () async {
    final db = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(db.close);

    final book = (await db.getAllBooks()).single;
    expect((book.id, book.title, book.author), (7, 'Moby Dick', 'Melville'));
    expect(book.coverImageBytes, [1, 2]);

    final progress = await db.getProgress(7);
    expect((progress!.chapterIndex, progress.wordIndex), (3, 42));

    final bookmark = (await db.getBookmarks(7)).single;
    expect((bookmark.chapterIndex, bookmark.wordIndex), (2, 9));
    expect(bookmark.description, 'Whale');
    expect(
      bookmark.createdAt,
      DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000),
    );

    expect(await db.getSetting('defaultWpm'), '450');
  });

  test('an upgraded database has the same schema as a new one', () async {
    final upgraded = AppDatabase.forTesting(NativeDatabase(file));
    final fresh = AppDatabase.forTesting();
    addTearDown(upgraded.close);
    addTearDown(fresh.close);

    final schema = await _schema(fresh);
    expect(schema, isNot(contains(startsWith('reading_sessions'))));
    expect(await _schema(upgraded), schema);
  });
}
