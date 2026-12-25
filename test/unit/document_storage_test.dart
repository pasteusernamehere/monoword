import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:rsvp_reader/core/storage/implementations/local_document_storage.dart';

void main() {
  group('LocalDocumentStorage', () {
    late Directory testDir;
    late LocalDocumentStorage storage;

    setUp(() async {
      // Create a temporary directory for testing using system temp
      final tempDir = Directory.systemTemp;
      testDir = Directory('${tempDir.path}/rsvp_test_storage_${DateTime.now().millisecondsSinceEpoch}');
      await testDir.create(recursive: true);
      
      storage = LocalDocumentStorage(testDir);
    });

    tearDown(() async {
      // Clean up test directory
      if (await testDir.exists()) {
        await testDir.delete(recursive: true);
      }
    });

    test('saves document and returns storage key', () async {
      final bytes = Uint8List.fromList([1, 2, 3, 4]);
      final key = await storage.saveDocument(bytes, 'test.epub');
      
      expect(key, isNotEmpty);
      
      final loaded = await storage.loadDocument(key);
      expect(loaded, equals(bytes));
    });

    test('deletes document from storage', () async {
      final bytes = Uint8List.fromList([1, 2, 3, 4]);
      final key = await storage.saveDocument(bytes, 'test.epub');
      
      // Verify it exists
      expect(await storage.loadDocument(key), isNotNull);
      
      // Delete it
      await storage.deleteDocument(key);
      
      // Verify it's gone
      expect(await storage.loadDocument(key), isNull);
    });

    test('handles multiple documents with unique keys', () async {
      final bytes1 = Uint8List.fromList([1, 2, 3]);
      final bytes2 = Uint8List.fromList([4, 5, 6]);
      
      final key1 = await storage.saveDocument(bytes1, 'doc1.epub');
      final key2 = await storage.saveDocument(bytes2, 'doc2.epub');
      
      expect(key1, isNot(equals(key2)));
      
      final loaded1 = await storage.loadDocument(key1);
      final loaded2 = await storage.loadDocument(key2);
      
      expect(loaded1, equals(bytes1));
      expect(loaded2, equals(bytes2));
    });

    test('returns null for non-existent document', () async {
      final result = await storage.loadDocument('nonexistent_key');
      expect(result, isNull);
    });
  });
}
