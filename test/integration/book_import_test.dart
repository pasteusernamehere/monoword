import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';

import 'package:rsvp_reader/core/platform/document_picker.dart';
import 'package:rsvp_reader/core/platform/document_storage.dart';
import 'package:rsvp_reader/core/storage/database.dart';
import 'package:rsvp_reader/features/epub_import/application/import_controller.dart';

/// Mock document picker that returns a test EPUB file
class MockDocumentPicker implements DocumentPicker {
  final PickedFile? fileToReturn;

  MockDocumentPicker({this.fileToReturn});

  @override
  Future<PickedFile?> pickEpub() async {
    return fileToReturn;
  }

  @override
  Future<List<PickedFile>> pickMultipleEpubs() async {
    return fileToReturn != null ? [fileToReturn!] : [];
  }
}

/// Mock document storage that stores files in memory
class MockDocumentStorage implements DocumentStorage {
  final Map<String, Uint8List> _files = {};

  @override
  Future<String> saveDocument(Uint8List bytes, String filename) async {
    final key = 'mock_${DateTime.now().millisecondsSinceEpoch}';
    _files[key] = bytes;
    return key;
  }

  @override
  Future<Uint8List?> loadDocument(String storageKey) async {
    return _files[storageKey];
  }

  @override
  Future<void> deleteDocument(String storageKey) async {
    _files.remove(storageKey);
  }
}

void main() {
  group('Book Import Workflow', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase.forTesting();
    });

    tearDown(() async {
      await db.close();
    });

    test(
      'complete import workflow parses EPUB and returns book metadata',
      () async {
        // Load test EPUB file
        final file = File('test/fixtures/epubs/alice_in_wonderland.epub');
        final bytes = await file.readAsBytes();

        final mockPicker = MockDocumentPicker(
          fileToReturn: PickedFile(name: 'alice.epub', bytes: bytes),
        );
        final mockStorage = MockDocumentStorage();

        final controller = ImportController(
          documentPicker: mockPicker,
          documentStorage: mockStorage,
          database: db,
        );

        // Run import workflow
        final result = await controller.importBook();

        // Verify success
        expect(result.isSuccess, isTrue);
        expect(result.book, isNotNull);
        expect(result.book!.title, contains('Alice'));
        expect(result.book!.author, isNotEmpty);
        expect(result.book!.chapters.length, greaterThan(0));
      },
    );

    test('import fails gracefully when no file selected', () async {
      final mockPicker = MockDocumentPicker(fileToReturn: null);
      final mockStorage = MockDocumentStorage();

      final controller = ImportController(
        documentPicker: mockPicker,
        documentStorage: mockStorage,
        database: db,
      );

      final result = await controller.importBook();

      expect(result.isSuccess, isFalse);
      expect(result.error, contains('No file selected'));
    });
  });
}
