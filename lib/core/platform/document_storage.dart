import 'dart:typed_data';

/// Abstract interface for storing and retrieving documents.
/// 
/// Handles copying imported files into app-managed storage,
/// which is required for iOS sandbox compatibility.
abstract class DocumentStorage {
  /// Save a document to app-managed storage.
  /// 
  /// Returns a unique storage key that can be used to retrieve the document later.
  Future<String> saveDocument(Uint8List bytes, String filename);

  /// Load a document from app-managed storage.
  /// 
  /// Returns null if the document doesn't exist or can't be read.
  Future<Uint8List?> loadDocument(String storageKey);

  /// Delete a document from app-managed storage.
  Future<void> deleteDocument(String storageKey);
}
