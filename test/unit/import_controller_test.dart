import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:monoword/core/models/epub_book.dart';
import 'package:monoword/core/platform/document_picker.dart';
import 'package:monoword/core/storage/database.dart';
import 'package:monoword/features/epub_import/application/epub_parser_service.dart';
import 'package:monoword/features/epub_import/application/import_controller.dart';
import 'package:monoword/features/epub_import/application/import_error.dart';

import '../helpers/epub_builder.dart';
import '../helpers/fakes.dart';

class FullStorage extends InMemoryDocumentStorage {
  @override
  Future<String> saveDocument(Uint8List bytes, String filename) =>
      throw Exception('Storage full');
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
  late InMemoryDocumentStorage storage;
  late FakeDocumentPicker picker;

  setUp(() {
    db = AppDatabase.forTesting();
    storage = InMemoryDocumentStorage();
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
    final bytes = buildEpub(
      title: 'Moby Dick',
      chapters: {for (var i = 0; i < 10; i++) 'Chapter $i': '<p>word</p>'},
    );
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
    expect(result.error, isA<FileUnreadable>());
  });

  test('an invalid EPUB is rejected and leaves no file behind', () async {
    final result = await controller().importBookFromBytes(
      bytes: Uint8List.fromList([0, 1, 2, 3]),
      filename: 'broken.epub',
    );
    expect(result.isSuccess, isFalse);
    expect(result.error, isA<InvalidBook>());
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

  test('stores the cover', () async {
    await controller(parser: CoverParser()).importBookFromBytes(
      bytes: Uint8List(1),
      filename: 'a.epub',
    );
    final book = (await db.getAllBooks()).single;
    expect(book.coverImageBytes, [1, 2, 3]);
  });

  group('the same file', () {
    final bytes = buildEpub(title: 'Emma', chapters: {'One': '<p>word</p>'});

    Future<ImportResult> import(Uint8List bytes, String filename) =>
        controller().importBookFromBytes(bytes: bytes, filename: filename);

    test('is refused, whatever its name', () async {
      expect((await import(bytes, 'a.epub')).isSuccess, isTrue);
      for (final name in ['a.epub', 'b.epub']) {
        final result = await import(bytes, name);
        expect(result.isSuccess, isFalse);
        expect(
          result.error,
          isA<AlreadyInLibrary>().having((e) => e.title, 'title', 'Emma'),
        );
      }
      expect(await db.getAllBooks(), hasLength(1));
      expect(storage.files.keys, ['a.epub']);
    });

    test('is added once when imported twice at the same time', () async {
      final results = await Future.wait([
        import(bytes, 'a.epub'),
        import(bytes, 'b.epub'),
      ]);
      expect(results.where((result) => result.isSuccess), hasLength(1));
      expect(
        results.singleWhere((result) => !result.isSuccess).error,
        isA<AlreadyInLibrary>(),
      );
      final book = (await db.getAllBooks()).single;
      expect(storage.files.keys, [book.storageKey]);
    });

    test('can be imported again after the book was removed', () async {
      await import(bytes, 'a.epub');
      await db.deleteBook((await db.getAllBooks()).single.id);
      expect((await import(bytes, 'a.epub')).isSuccess, isTrue);
    });
  });

  test('another file with the same title is imported', () async {
    for (final text in ['first edition', 'second edition']) {
      final result = await controller().importBookFromBytes(
        bytes: buildEpub(title: 'Emma', chapters: {'One': '<p>$text</p>'}),
        filename: '$text.epub',
      );
      expect(result.isSuccess, isTrue);
    }
    expect(await db.getAllBooks(), hasLength(2));
  });

  test('reports full storage', () async {
    storage = FullStorage();
    final result = await controller(parser: CoverParser()).importBookFromBytes(
      bytes: Uint8List(1),
      filename: 'a.epub',
    );
    expect(result.error, isA<BookNotSaved>());
    expect(await db.getAllBooks(), isEmpty);
  });
}
