import 'dart:typed_data';
import 'package:rsvp_reader/core/platform/document_storage.dart';

/// In-memory document storage for testing.
///
/// This implementation stores documents in memory instead of on the file system,
/// making it suitable for unit and integration tests that don't require actual
/// file I/O.
class InMemoryDocumentStorage implements DocumentStorage {
  final Map<String, Uint8List> _documents = {};

  @override
  Future<String> saveDocument(Uint8List bytes, String filename) async {
    // Use the filename as the storage key for simplicity in tests.
    _documents[filename] = bytes;
    return filename;
  }

  @override
  Future<Uint8List?> loadDocument(String storageKey) async {
    return _documents[storageKey];
  }

  @override
  Future<void> deleteDocument(String storageKey) async {
    _documents.remove(storageKey);
  }

  /// Clear all stored documents (useful for test cleanup).
  void clear() {
    _documents.clear();
  }
}