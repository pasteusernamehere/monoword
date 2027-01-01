import 'dart:developer' as developer;
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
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
  /// stored, and removed again if it cannot be added to the library. A file that
  /// is in the library already, under whatever name, is not added again.
  Future<ImportResult> importBookFromBytes({
    required Uint8List bytes,
    required String filename,
  }) async {
    final contentHash = sha256.convert(bytes).toString();
    try {
      final existing = await _database.getBookByContentHash(contentHash);
      if (existing != null) return _duplicate(existing);
    } catch (e, stackTrace) {
      return _failure(const BookNotSaved(), e, stackTrace);
    }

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
          contentHash: contentHash,
          coverImageBytes: Value(book.coverImageBytes),
        ),
      );
      return ImportResult(isSuccess: true, book: book);
    } catch (e, stackTrace) {
      if (storageKey != null) await _removeFile(storageKey);
      // Another import of the same file may have finished in the meantime.
      final existing = await _findBook(contentHash);
      if (existing != null) return _duplicate(existing);
      return _failure(const BookNotSaved(), e, stackTrace);
    }
  }

  ImportResult _duplicate(Book existing) => ImportResult(
        isSuccess: false,
        error: AlreadyInLibrary(existing.title),
      );

  /// The book with this content, or null if there is none or the database
  /// fails: the caller is already handling an error.
  Future<Book?> _findBook(String contentHash) async {
    try {
      return await _database.getBookByContentHash(contentHash);
    } catch (e) {
      developer.log(
        'Could not look for a duplicate',
        name: 'ImportController',
        error: e,
      );
      return null;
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
