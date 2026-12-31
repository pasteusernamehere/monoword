import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../document_storage.dart';

/// Stores documents as files in the app's private folder.
class FileSystemDocumentStorage implements DocumentStorage {
  late final Future<Directory> _folder = _createFolder();

  static Future<Directory> _createFolder() async {
    final documents = await getApplicationDocumentsDirectory();
    return Directory(p.join(documents.path, 'epubs')).create(recursive: true);
  }

  Future<File> _file(String storageKey) async =>
      File(p.join((await _folder).path, storageKey));

  @override
  Future<String> saveDocument(Uint8List bytes, String filename) async {
    // The name comes from outside the app: it must not leave the folder.
    final safeName =
        p.basename(filename).replaceAll(RegExp(r'[^\w\-_\.]'), '_');
    final storageKey = '${DateTime.now().microsecondsSinceEpoch}_$safeName';

    await (await _file(storageKey)).writeAsBytes(bytes);
    return storageKey;
  }

  @override
  Future<Uint8List?> loadDocument(String storageKey) async {
    final file = await _file(storageKey);
    return await file.exists() ? file.readAsBytes() : null;
  }

  @override
  Future<void> deleteDocument(String storageKey) async {
    final file = await _file(storageKey);
    if (await file.exists()) await file.delete();
  }
}
