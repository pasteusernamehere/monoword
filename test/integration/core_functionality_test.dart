import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart' show Value;

import 'package:rsvp_reader/core/platform/providers.dart';
import 'package:rsvp_reader/core/storage/database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Mock the path_provider plugin channel so FileSystemDocumentStorage
  // can be tested without a real device.
  const channel = MethodChannel('plugins.flutter.io/path_provider');
  final tempDir = Directory.systemTemp.createTempSync('rsvp_storage_test');

  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getApplicationDocumentsDirectory') {
        return tempDir.path;
      }
      return null;
    });
  });

  tearDownAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  group('RSVP Reader - Core Functionality', () {
    test('FileSystemDocumentStorage saves and loads files correctly', () async {
      final storage = FileSystemDocumentStorage();

      // Create test data
      final testData = Uint8List.fromList([1, 2, 3, 4, 5]);
      final filename = 'test.epub';

      // Save it
      final storageKey = await storage.saveDocument(testData, filename);
      expect(storageKey, isNotEmpty);
      expect(storageKey, contains(filename));

      // Load it back
      final loaded = await storage.loadDocument(storageKey);
      expect(loaded, isNotNull);
      expect(loaded, equals(testData));

      // Delete it
      await storage.deleteDocument(storageKey);
      final afterDelete = await storage.loadDocument(storageKey);
      expect(afterDelete, isNull);
    });

    test('Database can be created and closed', () async {
      final db = AppDatabase.forTesting();
      expect(db, isNotNull);
      await db.close();
    });

    test('Database can save and retrieve books', () async {
      final db = AppDatabase.forTesting();
      
      // Insert a book
      final bookId = await db.insertBook(
        BooksCompanion.insert(
          title: 'Test Book',
          author: const Value('Test Author'),
          storageKey: 'test_key',
        ),
      );
      
      expect(bookId, greaterThan(0));
      
      // Retrieve it
      final books = await db.getAllBooks();
      expect(books.length, equals(1));
      expect(books.first.title, equals('Test Book'));
      
      await db.close();
    });
  });
}
