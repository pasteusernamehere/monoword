import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:monoword/core/platform/document_picker.dart';
import 'package:monoword/core/platform/document_storage.dart';
import 'package:monoword/core/storage/database.dart';
import 'package:monoword/features/epub_import/application/import_controller.dart';
import 'package:monoword/features/epub_import/application/epub_parser_service.dart';
import 'package:monoword/core/models/epub_book.dart';

/// Mock document picker for testing.
class MockDocumentPicker implements DocumentPicker {
  @override
  Future<PickedFile?> pickEpub() async {
    return null; // Not used in importBookFromBytes tests
  }
}

/// In-memory document storage for testing.
class InMemoryDocumentStorage implements DocumentStorage {
  final Map<String, Uint8List> _storage = {};
  int saveCallCount = 0;

  @override
  Future<String> saveDocument(Uint8List bytes, String filename) async {
    saveCallCount++;
    final key = 'test_${DateTime.now().millisecondsSinceEpoch}_$filename';
    _storage[key] = bytes;
    return key;
  }

  @override
  Future<Uint8List?> loadDocument(String storageKey) async {
    return _storage[storageKey];
  }

  @override
  Future<void> deleteDocument(String storageKey) async {
    _storage.remove(storageKey);
  }
}

/// Mock EPUB parser service for testing.
class MockEpubParserService implements EpubParserService {
  Exception? exceptionToThrow;
  
  @override
  Future<EpubBook> parse(Uint8List bytes) async {
    if (exceptionToThrow != null) throw exceptionToThrow!;
    
    // Return a mock book for testing
    return EpubBook(
      title: 'Test Book',
      author: 'Test Author',
      chapters: [],
      coverImageBytes: null,
    );
  }
  
  @override
  Future<String?> loadChapterContent(Uint8List epubBytes, String contentFileName) async {
    return null;
  }
}

void main() {
  group('ImportController.importBookFromBytes', () {
    late AppDatabase database;
    late InMemoryDocumentStorage storage;
    late MockEpubParserService parserService;

    setUp(() async {
      database = AppDatabase.forTesting();
      storage = InMemoryDocumentStorage();
      parserService = MockEpubParserService();
    });

    tearDown(() async {
      await database.close();
    });

    test('successfully imports valid EPUB bytes', () async {
      final controller = ImportController(
        documentPicker: MockDocumentPicker(),
        documentStorage: storage,
        database: database,
        parserService: parserService,
      );

      // Use valid EPUB-like bytes
      final epubBytes = Uint8List.fromList([0x50, 0x4B, 0x03, 0x04]);

      final result = await controller.importBookFromBytes(
        bytes: epubBytes,
        filename: 'valid_book.epub',
      );

      expect(result.isSuccess, isTrue);
      expect(result.book, isNotNull);
      expect(result.book?.title, equals('Test Book'));
      expect(result.storageKey, isNotNull);
      expect(result.error, isNull);
      
      // Verify storage was called
      expect(storage.saveCallCount, greaterThan(0));
    });

    test('handles invalid EPUB bytes gracefully', () async {
      final controller = ImportController(
        documentPicker: MockDocumentPicker(),
        documentStorage: storage,
        database: database,
        parserService: parserService,
      );

      // Use invalid bytes that will cause parsing to fail
      parserService.exceptionToThrow = Exception('Invalid EPUB structure');

      final result = await controller.importBookFromBytes(
        bytes: Uint8List.fromList([0, 1, 2, 3]),
        filename: 'invalid.epub',
      );

      expect(result.isSuccess, isFalse);
      expect(result.error, contains('Import failed'));
      expect(result.book, isNull);
    });

    test('saves book to storage before parsing', () async {
      final controller = ImportController(
        documentPicker: MockDocumentPicker(),
        documentStorage: storage,
        database: database,
        parserService: parserService,
      );

      final epubBytes = Uint8List.fromList([0x50, 0x4B, 0x03, 0x04]);

      final result = await controller.importBookFromBytes(
        bytes: epubBytes,
        filename: 'storage_test.epub',
      );

      expect(result.isSuccess, isTrue);
      expect(storage.saveCallCount, equals(1)); // One save for the book
      
      // Verify the data was actually saved
      final loadedBytes = await storage.loadDocument(result.storageKey!);
      expect(loadedBytes, isNotNull);
      expect(loadedBytes, equals(epubBytes));
    });

    test('inserts book into database', () async {
      final controller = ImportController(
        documentPicker: MockDocumentPicker(),
        documentStorage: storage,
        database: database,
        parserService: parserService,
      );

      final epubBytes = Uint8List.fromList([0x50, 0x4B, 0x03, 0x04]);

      final result = await controller.importBookFromBytes(
        bytes: epubBytes,
        filename: 'database_test.epub',
      );

      expect(result.isSuccess, isTrue);
      
      // Verify book was inserted into database
      final books = await database.getAllBooks();
      expect(books.length, equals(1));
      expect(books.first.title, equals('Test Book'));
    });

    test('handles parser service errors', () async {
      final controller = ImportController(
        documentPicker: MockDocumentPicker(),
        documentStorage: storage,
        database: database,
        parserService: parserService,
      );

      // Make parser throw an exception
      parserService.exceptionToThrow = Exception('Corrupted EPUB file');

      final result = await controller.importBookFromBytes(
        bytes: Uint8List.fromList([0xFF, 0xD8, 0xFF]), // JPEG header, not EPUB
        filename: 'corrupted.epub',
      );

      expect(result.isSuccess, isFalse);
      expect(result.error, contains('Import failed'));
      expect(result.error, contains('Corrupted EPUB file'));
    });

    test('handles storage errors gracefully', () async {
      // Create a storage that throws on save
      final failingStorage = _FailingDocumentStorage();
      
      final controller = ImportController(
        documentPicker: MockDocumentPicker(),
        documentStorage: failingStorage,
        database: database,
        parserService: parserService,
      );

      final result = await controller.importBookFromBytes(
        bytes: Uint8List.fromList([0x50, 0x4B, 0x03, 0x04]),
        filename: 'storage_error.epub',
      );

      expect(result.isSuccess, isFalse);
      expect(result.error, contains('Import failed'));
    });

    test('loadBookBytes retrieves saved bytes', () async {
      final controller = ImportController(
        documentPicker: MockDocumentPicker(),
        documentStorage: storage,
        database: database,
        parserService: parserService,
      );

      final originalBytes = Uint8List.fromList([0x50, 0x4B, 0x03, 0x04]);

      // Import a book
      final result = await controller.importBookFromBytes(
        bytes: originalBytes,
        filename: 'load_test.epub',
      );

      expect(result.isSuccess, isTrue);

      // Load the bytes back
      final loadedBytes = await controller.loadBookBytes(result.storageKey!);

      expect(loadedBytes, isNotNull);
      expect(loadedBytes, equals(originalBytes));
    });

    test('loadBookBytes returns null for non-existent key', () async {
      final controller = ImportController(
        documentPicker: MockDocumentPicker(),
        documentStorage: storage,
        database: database,
        parserService: parserService,
      );

      final result = await controller.loadBookBytes('non_existent_key');

      expect(result, isNull);
    });
  });
}

/// Document storage that always fails on save.
class _FailingDocumentStorage implements DocumentStorage {
  @override
  Future<String> saveDocument(Uint8List bytes, String filename) async {
    throw Exception('Storage full');
  }

  @override
  Future<Uint8List?> loadDocument(String storageKey) async {
    return null;
  }

  @override
  Future<void> deleteDocument(String storageKey) async {}
}
