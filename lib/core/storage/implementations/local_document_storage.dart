import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import '../../platform/document_storage.dart';

/// Local file system implementation of DocumentStorage.
/// 
/// Stores documents in the app's documents directory with unique keys.
/// Works correctly within iOS and Android sandbox restrictions.
class LocalDocumentStorage implements DocumentStorage {
  LocalDocumentStorage(this._storageDirectory);

  final Directory _storageDirectory;
  final Random _random = Random();

  @override
  Future<String> saveDocument(Uint8List bytes, String filename) async {
    // Ensure storage directory exists
    if (!await _storageDirectory.exists()) {
      await _storageDirectory.create(recursive: true);
    }

    // Generate unique storage key (timestamp + random suffix)
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = _random.nextInt(999999);
    final key = '${timestamp}_$random';

    // Determine file extension from original filename
    final extension = filename.split('.').last;
    final storagePath = '${_storageDirectory.path}/$key.$extension';

    // Write bytes to file
    final file = File(storagePath);
    await file.writeAsBytes(bytes);

    return key;
  }

  @override
  Future<Uint8List?> loadDocument(String storageKey) async {
    // Try to find the file with any extension
    final files = _storageDirectory.listSync();
    
    for (final entity in files) {
      if (entity is File) {
        final name = entity.path.split('/').last;
        if (name.startsWith('$storageKey.')) {
          return await entity.readAsBytes();
        }
      }
    }

    return null;
  }

  @override
  Future<void> deleteDocument(String storageKey) async {
    // Try to find and delete the file with any extension
    final files = _storageDirectory.listSync();
    
    for (final entity in files) {
      if (entity is File) {
        final name = entity.path.split('/').last;
        if (name.startsWith('$storageKey.')) {
          await entity.delete();
          break;
        }
      }
    }
  }
}
