import 'dart:developer' as developer;
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' show Value;
import 'package:path/path.dart' as p;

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

  /// Lets the user pick an EPUB and imports it.
  ///
  /// Returns null when the user cancels the picker.
  Future<ImportResult?> importBook() async {
    final PickedFile? file;
    try {
      file = await _documentPicker.pickEpub();
    } catch (e, stackTrace) {
      return _failure(e, stackTrace);
    }
    if (file == null) return null;
    return importBookFromBytes(bytes: file.bytes, filename: file.name);
  }

  /// Imports an EPUB that has already been read into memory.
  ///
  /// The book is parsed before anything is stored, and stored files are removed
  /// again if a later step fails, so a failed import leaves nothing behind.
  Future<ImportResult> importBookFromBytes({
    required Uint8List bytes,
    required String filename,
  }) async {
    final storedKeys = <String>[];
    try {
      final book = await _parserService.parse(bytes);

      final storageKey = await _documentStorage.saveDocument(bytes, filename);
      storedKeys.add(storageKey);

      final coverKey = await _saveCover(book.coverImageBytes, storageKey);
      if (coverKey != null) storedKeys.add(coverKey);

      await _database.insertBook(
        BooksCompanion.insert(
          title: book.title,
          author: Value(book.author),
          storageKey: storageKey,
          coverImagePath: Value(coverKey),
          coverImageBytes: Value(book.coverImageBytes),
        ),
      );
      return ImportResult(isSuccess: true, book: book, storageKey: storageKey);
    } catch (e, stackTrace) {
      await _removeFiles(storedKeys);
      return _failure(e, stackTrace);
    }
  }

  ImportResult _failure(Object error, StackTrace stackTrace) {
    developer.log(
      'Import failed',
      name: 'ImportController',
      error: error,
      stackTrace: stackTrace,
    );
    return ImportResult(isSuccess: false, error: 'Import failed: $error');
  }

  /// Stores the cover next to the book. A book without a usable cover is still
  /// worth importing, so failures only cost the cover.
  Future<String?> _saveCover(Uint8List? cover, String bookKey) async {
    if (cover == null) return null;
    try {
      return await _documentStorage.saveDocument(
        cover,
        'cover_${p.basenameWithoutExtension(bookKey)}.jpg',
      );
    } catch (e) {
      developer.log('Cover not saved', name: 'ImportController', error: e);
      return null;
    }
  }

  Future<void> _removeFiles(List<String> keys) async {
    for (final key in keys) {
      try {
        await _documentStorage.deleteDocument(key);
      } catch (e) {
        developer.log('Could not remove $key', name: 'ImportController', error: e);
      }
    }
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
