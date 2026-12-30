import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import 'document_picker.dart';
import 'document_storage.dart';
import 'shared_file_receiver.dart';
import 'implementations/native_document_picker.dart';
import 'implementations/flutter_sharing_intent_receiver.dart';

/// Real implementation of DocumentStorage using the file system.
class FileSystemDocumentStorage implements DocumentStorage {
  Directory? _storageDir;
  
  // Cache for loaded cover images to avoid repeated file reads
  // Uses LinkedHashMap to maintain insertion order for LRU eviction
  final Map<String, Uint8List> _coverCache = {};
  static const int _maxCoverCacheSize = 50; // Maximum number of covers to cache

  /// Sanitize filename to prevent path traversal attacks
  String _sanitizeFilename(String filename) {
    return p.basename(filename).replaceAll(RegExp(r'[^\w\-_\.]'), '_');
  }

  Future<Directory> _getStorageDir() async {
    if (_storageDir != null) return _storageDir!;
    
    final appDir = await getApplicationDocumentsDirectory();
    _storageDir = Directory(p.join(appDir.path, 'epubs'));
    if (!await _storageDir!.exists()) {
      await _storageDir!.create(recursive: true);
    }
    return _storageDir!;
  }

  @override
  Future<String> saveDocument(Uint8List bytes, String filename) async {
    final storageDir = await _getStorageDir();
    
    // Sanitize filename to prevent path traversal
    final sanitizedFilename = _sanitizeFilename(filename);
    
    // Generate unique storage key
    final storageKey = '${DateTime.now().millisecondsSinceEpoch}_$sanitizedFilename';
    final file = File(p.join(storageDir.path, storageKey));
    
    await file.writeAsBytes(bytes);
    return storageKey;
  }

  @override
  Future<Uint8List?> loadDocument(String storageKey) async {
    // Check cache first for cover images
    if (storageKey.startsWith('cover_')) {
      final cached = _coverCache[storageKey];
      if (cached != null) {
        return cached;
      }
    }
    
    final storageDir = await _getStorageDir();
    
    final file = File(p.join(storageDir.path, storageKey));
    if (!await file.exists()) {
      return null;
    }
    
    final bytes = await file.readAsBytes();
    
    // Cache cover images for faster subsequent loads
    if (storageKey.startsWith('cover_')) {
      // Remove oldest entry if cache is full (LRU eviction)
      if (_coverCache.length >= _maxCoverCacheSize) {
        final oldestKey = _coverCache.keys.first;
        _coverCache.remove(oldestKey);
      }
      _coverCache[storageKey] = bytes;
    }
    
    return bytes;
  }

  @override
  Future<void> deleteDocument(String storageKey) async {
    final storageDir = await _getStorageDir();
    
    final file = File(p.join(storageDir.path, storageKey));
    if (await file.exists()) {
      await file.delete();
    }
    
    // Remove from cache
    _coverCache.remove(storageKey);
  }
  
  /// Clear the cover image cache.
  void clearCache() {
    _coverCache.clear();
  }
}

/// Riverpod provider for DocumentPicker.
///
/// Uses native implementation that works on Android, iOS, and desktop.
final documentPickerProvider = Provider<DocumentPicker>((ref) {
  return NativeDocumentPicker();
});

/// Riverpod provider for DocumentStorage.
/// 
/// Uses real file system storage implementation.
final documentStorageProvider = Provider<DocumentStorage>((ref) {
  return FileSystemDocumentStorage();
});

/// Provider for the shared file receiver.
///
/// Uses flutter_sharing_intent implementation by default.
/// Can be overridden in tests with a mock implementation.
final sharedFileReceiverProvider = Provider<SharedFileReceiver>((ref) {
  final receiver = FlutterSharingIntentReceiver();
  
  // Ensure cleanup when provider is disposed
  ref.onDispose(() {
    receiver.dispose();
  });
  
  return receiver;
});
