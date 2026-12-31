import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoword/core/platform/implementations/file_system_document_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory documents;

  setUp(() {
    documents = Directory.systemTemp.createTempSync();
    addTearDown(() => documents.deleteSync(recursive: true));
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => documents.path,
    );
  });

  final bytes = Uint8List.fromList([1, 2, 3]);

  test('documents survive a restart until they are deleted', () async {
    final key =
        await FileSystemDocumentStorage().saveDocument(bytes, 'book.epub');

    final storage = FileSystemDocumentStorage();
    expect(await storage.loadDocument(key), bytes);
    await storage.deleteDocument(key);
    expect(await storage.loadDocument(key), isNull);
    // Deleting twice is harmless.
    await storage.deleteDocument(key);
  });

  test('files of the same name do not replace each other', () async {
    final storage = FileSystemDocumentStorage();
    final first = await storage.saveDocument(bytes, 'book.epub');
    await Future<void>.delayed(const Duration(milliseconds: 1));
    final second = await storage.saveDocument(Uint8List(0), 'book.epub');
    expect(second, isNot(first));
    expect(await storage.loadDocument(first), bytes);
  });

  test('a hostile name cannot leave the folder', () async {
    await FileSystemDocumentStorage()
        .saveDocument(bytes, '../../etc/pass wd;.epub');
    final files = documents.listSync(recursive: true).whereType<File>();
    expect(files.single.parent.path, '${documents.path}/epubs');
    expect(files.single.path, endsWith('_pass_wd_.epub'));
  });
}
