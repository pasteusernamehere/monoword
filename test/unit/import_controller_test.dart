import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:monoword/core/models/epub_book.dart';
import 'package:monoword/core/platform/document_picker.dart';
import 'package:monoword/core/platform/document_storage.dart';
import 'package:monoword/core/storage/database.dart';
import 'package:monoword/features/epub_import/application/epub_parser_service.dart';
import 'package:monoword/features/epub_import/application/import_controller.dart';

import '../helpers/test_app.dart';

class RecordingStorage implements DocumentStorage {
  final files = <String, Uint8List>{};
  bool failOnCover = false;
  bool failAlways = false;

  @override
  Future<String> saveDocument(Uint8List bytes, String filename) async {
    if (failAlways || (failOnCover && filename.startsWith('cover_'))) {
      throw Exception('Storage full');
    }
    files[filename] = bytes;
    return filename;
  }

  @override
  Future<Uint8List?> loadDocument(String storageKey) async => files[storageKey];

  @override
  Future<void> deleteDocument(String storageKey) async =>
      files.remove(storageKey);
}

class CoverParser extends EpubParserService {
  @override
  Future<EpubBook> parse(Uint8List bytes) async => EpubBook(
        title: 'Covered',
        author: 'Author',
        coverImageBytes: Uint8List.fromList([1, 2, 3]),
        chapters: const [],
      );
}

class FailingPicker implements DocumentPicker {
  @override
  Future<PickedFile?> pickEpub() => throw Exception('No file browser');
}

void main() {
  late AppDatabase db;
  late RecordingStorage storage;
  late FakeDocumentPicker picker;

  setUp(() {
    db = AppDatabase.forTesting();
    storage = RecordingStorage();
    picker = FakeDocumentPicker();
  });
  tearDown(() => db.close());

  ImportController controller({
    EpubParserService? parser,
    DocumentPicker? documentPicker,
  }) =>
      ImportController(
        documentPicker: documentPicker ?? picker,
        documentStorage: storage,
        database: db,
        parserService: parser,
      );

  test('stores the picked book and adds it to the library', () async {
    final bytes = TestApp.fixture('moby_dick.epub');
    picker.file = PickedFile(name: 'moby.epub', bytes: bytes);

    final result = await controller().importBook();

    expect(result!.isSuccess, isTrue);
    expect(result.book!.chapters, hasLength(10));
    final book = (await db.getAllBooks()).single;
    expect(book.title, result.book!.title);
    expect(storage.files[book.storageKey], bytes);
  });

  test('cancelling the picker is not an error', () async {
    expect(await controller().importBook(), isNull);
    expect(await db.getAllBooks(), isEmpty);
  });

  test('reports a picker failure', () async {
    final result =
        await controller(documentPicker: FailingPicker()).importBook();
    expect(result!.isSuccess, isFalse);
    expect(result.error, contains('No file browser'));
  });

  test('an invalid EPUB is rejected and leaves no file behind', () async {
    final result = await controller().importBookFromBytes(
      bytes: Uint8List.fromList([0, 1, 2, 3]),
      filename: 'broken.epub',
    );
    expect(result.isSuccess, isFalse);
    expect(result.error, startsWith('Import failed'));
    expect(storage.files, isEmpty);
    expect(await db.getAllBooks(), isEmpty);
  });

  test('stored files are removed when the database insert fails', () async {
    await db.customStatement('DROP TABLE books');
    final result = await controller(parser: CoverParser()).importBookFromBytes(
      bytes: Uint8List(1),
      filename: 'a.epub',
    );
    expect(result.isSuccess, isFalse);
    expect(storage.files, isEmpty);
  });

  test('stores the cover for the library and the reader', () async {
    await controller(parser: CoverParser()).importBookFromBytes(
      bytes: Uint8List(1),
      filename: 'a.epub',
    );
    final book = (await db.getAllBooks()).single;
    expect(book.coverImageBytes, [1, 2, 3]);
    expect(storage.files[book.coverImagePath], [1, 2, 3]);
  });

  test('a cover that cannot be stored does not stop the import', () async {
    storage.failOnCover = true;
    final result = await controller(parser: CoverParser()).importBookFromBytes(
      bytes: Uint8List(1),
      filename: 'a.epub',
    );
    expect(result.isSuccess, isTrue);
    expect((await db.getAllBooks()).single.coverImagePath, isNull);
  });

  test('reports full storage', () async {
    storage.failAlways = true;
    final result = await controller(parser: CoverParser()).importBookFromBytes(
      bytes: Uint8List(1),
      filename: 'a.epub',
    );
    expect(result.error, contains('Storage full'));
    expect(await db.getAllBooks(), isEmpty);
  });
}
