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
import 'import_error.dart';

/// Result of a book import operation.
class ImportResult {
  const ImportResult({
    required this.isSuccess,
    this.book,
    this.error,
  });

  final bool isSuccess;
  final EpubBook? book;
  final ImportError? error;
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
      return _failure(const FileUnreadable(), e, stackTrace);
    }
    if (file == null) return null;
    return importBookFromBytes(bytes: file.bytes, filename: file.name);
  }

  /// Imports an EPUB that has already been read into memory.
  ///
  /// A failed import leaves nothing behind: the book is parsed before it is
  /// stored, and removed again if it cannot be added to the library.
  Future<ImportResult> importBookFromBytes({
    required Uint8List bytes,
    required String filename,
  }) async {
    final EpubBook book;
    try {
      book = await _parserService.parse(bytes);
    } catch (e, stackTrace) {
      return _failure(const InvalidBook(), e, stackTrace);
    }

    String? storageKey;
    try {
      storageKey = await _documentStorage.saveDocument(bytes, filename);
      await _database.insertBook(
        BooksCompanion.insert(
          title: book.title ?? '',
          author: Value(book.author),
          storageKey: storageKey,
          coverImageBytes: Value(book.coverImageBytes),
        ),
      );
      return ImportResult(isSuccess: true, book: book);
    } catch (e, stackTrace) {
      if (storageKey != null) await _removeFile(storageKey);
      return _failure(const BookNotSaved(), e, stackTrace);
    }
  }

  ImportResult _failure(
    ImportError reason,
    Object error,
    StackTrace stackTrace,
  ) {
    developer.log(
      'Import failed',
      name: 'ImportController',
      error: error,
      stackTrace: stackTrace,
    );
    return ImportResult(isSuccess: false, error: reason);
  }

  Future<void> _removeFile(String key) async {
    try {
      await _documentStorage.deleteDocument(key);
    } catch (e) {
      developer.log('Could not remove $key', name: 'ImportController', error: e);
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
