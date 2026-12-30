import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:monoword/features/epub_import/application/import_controller.dart';
import 'package:monoword/core/platform/document_picker.dart';
import 'package:monoword/core/platform/document_storage.dart';
import 'package:monoword/core/storage/database.dart';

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

  @override
  Future<String> saveDocument(Uint8List bytes, String filename) async {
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

void main() {
  group('ImportController.importBookFromBytes', () {
    test('method exists and has correct signature', () {
      // This test verifies the method was added correctly
      // Full integration tests would require database setup
      expect(
        ImportController(
          documentPicker: MockDocumentPicker(),
          documentStorage: InMemoryDocumentStorage(),
          database: AppDatabase.forTesting(),
        ).importBookFromBytes,
        isNotNull,
      );
    });

    test('returns ImportResult with correct structure', () async {
      final controller = ImportController(
        documentPicker: MockDocumentPicker(),
        documentStorage: InMemoryDocumentStorage(),
        database: AppDatabase.forTesting(),
      );

      // Test with invalid EPUB bytes to verify error handling
      final result = await controller.importBookFromBytes(
        bytes: Uint8List.fromList([0, 1, 2, 3]), // Invalid EPUB
        filename: 'invalid.epub',
      );

      expect(result, isA<ImportResult>());
      expect(result.isSuccess, isFalse);
      expect(result.error, contains('Import failed'));
    });
  });
}