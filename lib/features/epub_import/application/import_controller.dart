import 'dart:typed_data';

import '../../../core/models/epub_book.dart';
import '../../../core/platform/document_picker.dart';
import '../../../core/platform/document_storage.dart';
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

/// State for import progress tracking.
class ImportProgress {
  const ImportProgress({
    required this.isImporting,
    this.progress = 0.0,
    this.error,
  });

  final bool isImporting;
  final double progress; // 0.0 to 1.0
  final String? error;

  ImportProgress copyWith({
    bool? isImporting,
    double? progress,
    String? error,
  }) {
    return ImportProgress(
      isImporting: isImporting ?? this.isImporting,
      progress: progress ?? this.progress,
      error: error,
    );
  }
}

/// Controller for orchestrating the book import workflow.
/// 
/// Handles: file picking → storage → parsing → (future: database insertion)
class ImportController {
  ImportController({
    required this._documentPicker,
    required this._documentStorage,
    EpubParserService? parserService,
  })  : _parserService = parserService ?? EpubParserService();

  final DocumentPicker _documentPicker;
  final DocumentStorage _documentStorage;
  final EpubParserService _parserService;

  /// Import a book from the device's file system.
  /// 
  /// Workflow:
  /// 1. Pick EPUB file via document picker
  /// 2. Save to app-managed storage
  /// 3. Parse EPUB metadata and chapters
  /// 4. Return result with book data (database insertion in future task)
  Future<ImportResult> importBook({
    void Function(double progress)? onProgress,
  }) async {
    try {
      // Step 1: Pick file
      onProgress?.call(0.1);
      final pickedFile = await _documentPicker.pickEpub();
      
      if (pickedFile == null) {
        return const ImportResult(
          isSuccess: false,
          error: 'No file selected',
        );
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

      // Step 4: Return success result
      onProgress?.call(1.0);
      // Note: Database insertion will be added in Task 3.5
      return ImportResult(
        isSuccess: true,
        book: book,
        storageKey: storageKey,
      );
    } catch (e) {
      return ImportResult(
        isSuccess: false,
        error: 'Import failed: $e',
      );
    }
  }

  /// Load the bytes for a previously imported book.
  Future<Uint8List?> loadBookBytes(String storageKey) async {
    return await _documentStorage.loadDocument(storageKey);
  }
}
