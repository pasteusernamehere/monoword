import 'dart:developer' as developer;
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' show Value;

import '../../../core/models/epub_book.dart';
import '../../../core/platform/document_picker.dart';
import '../../../core/platform/document_storage.dart';
import '../../../core/platform/providers.dart';
import '../../../core/storage/database.dart';
import '../../../core/storage/database_provider.dart';
import 'epub_parser_service.dart';

/// Result of a book import operation.
class ImportResult {
  const ImportResult({
    required this.isSuccess,
    this.book,
    this.storageKey,
    this.error,
  });

  final bool isSuccess;
  final EpubBook? book;
  final String? storageKey;
  final String? error;
}

/// Controller for orchestrating the book import workflow.
///
/// Handles: file picking → storage → parsing → database insertion
class ImportController {
  ImportController({
    required this._documentPicker,
    required this._documentStorage,
    required this._database,
    EpubParserService? parserService,
  }) : _parserService = parserService ?? EpubParserService();

  final DocumentPicker _documentPicker;
  final DocumentStorage _documentStorage;
  final AppDatabase _database;
  final EpubParserService _parserService;

  /// Import a book from the device's file system.
  ///
  /// Workflow:
  /// 1. Pick EPUB file via document picker
  /// 2. Save to app-managed storage
  /// 3. Parse EPUB metadata and chapters
  /// 4. Insert into database
  Future<ImportResult> importBook({
    void Function(double progress)? onProgress,
  }) async {
    try {
      // Step 1: Pick file
      onProgress?.call(0.1);
      final pickedFile = await _documentPicker.pickEpub();

      if (pickedFile == null) {
        return const ImportResult(isSuccess: false, error: 'No file selected');
      }

      // Step 2: Save to storage
      onProgress?.call(0.3);
      final storageKey = await _documentStorage.saveDocument(
        pickedFile.bytes,
        pickedFile.name,
      );

      // Step 3: Parse EPUB
      onProgress?.call(0.6);
      final book = await _parserService.parse(pickedFile.bytes);

      // Step 4: Save cover image if present
      String? coverImagePath;
      if (book.coverImageBytes != null) {
        try {
          coverImagePath = await _saveCoverImage(
            book.coverImageBytes!,
            storageKey,
          );
        } catch (e) {
          // Cover save failed, continue without cover
          developer.log('Failed to save cover image: $e', name: 'ImportController', error: e);
        }
      }

      // Step 5: Insert into database (store cover image bytes directly for instant loading)
      onProgress?.call(0.8);
      await _database.insertBook(
        BooksCompanion.insert(
          title: book.title,
          author: Value(book.author),
          storageKey: storageKey,
          coverImagePath: Value(coverImagePath),
          coverImageBytes: Value(book.coverImageBytes),
        ),
      );

      // Step 6: Return success result
      onProgress?.call(1.0);
      return ImportResult(isSuccess: true, book: book, storageKey: storageKey);
    } catch (e, stackTrace) {
      // Log the error for debugging
      developer.log('Import failed with error: $e', name: 'ImportController', error: e, stackTrace: stackTrace);
      
      return ImportResult(isSuccess: false, error: 'Import failed: $e');
    }
  }

  /// Import a book from bytes (used by share-to-import feature).
  ///
  /// This method skips the file picker step and imports directly from bytes.
  Future<ImportResult> importBookFromBytes({
    required Uint8List bytes,
    required String filename,
  }) async {
    try {
      // Step 1: Save to storage
      final storageKey = await _documentStorage.saveDocument(bytes, filename);

      // Step 2: Parse EPUB
      final book = await _parserService.parse(bytes);

      // Step 3: Save cover image if present
      String? coverImagePath;
      if (book.coverImageBytes != null) {
        try {
          coverImagePath = await _saveCoverImage(
            book.coverImageBytes!,
            storageKey,
          );
        } catch (e) {
          developer.log('Failed to save cover image: $e', 
              name: 'ImportController', error: e);
        }
      }

      // Step 4: Insert into database
      await _database.insertBook(
        BooksCompanion.insert(
          title: book.title,
          author: Value(book.author),
          storageKey: storageKey,
          coverImagePath: Value(coverImagePath),
          coverImageBytes: Value(book.coverImageBytes),
        ),
      );

      return ImportResult(isSuccess: true, book: book, storageKey: storageKey);
    } catch (e, stackTrace) {
      developer.log('Import failed with error: $e', 
          name: 'ImportController', error: e, stackTrace: stackTrace);
      
      return ImportResult(isSuccess: false, error: 'Import failed: $e');
    }
  }

  /// Load the bytes for a previously imported book.
  Future<Uint8List?> loadBookBytes(String storageKey) async {
    return await _documentStorage.loadDocument(storageKey);
  }

  /// Save cover image to app-managed storage.
  ///
  /// Returns the storage key for the saved cover image.
  Future<String> _saveCoverImage(Uint8List coverBytes, String bookStorageKey) async {
    // Create a cover filename based on the book's storage key
    final coverFilename = 'cover_${bookStorageKey.replaceAll(RegExp(r'\.[^.]+$'), '')}.jpg';
    
    // Save to document storage
    return await _documentStorage.saveDocument(coverBytes, coverFilename);
  }
}

/// Provider for the import controller.
final importControllerProvider = Provider<ImportController>((ref) {
  return ImportController(
    documentPicker: ref.watch(documentPickerProvider),
    documentStorage: ref.watch(documentStorageProvider),
    database: ref.watch(databaseProvider),
  );
});
