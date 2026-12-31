import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_sharing_intent/flutter_sharing_intent.dart';
import 'package:flutter_sharing_intent/model/sharing_file.dart' as fsi;
import 'package:flutter_test/flutter_test.dart';
import 'package:monoword/core/platform/implementations/flutter_sharing_intent_receiver.dart';
import 'package:monoword/core/platform/shared_file_receiver.dart';

class FakePlugin extends Fake implements FlutterSharingIntent {
  FakePlugin(this.sharedFiles);

  @override
  final Stream<List<fsi.SharedFile>> sharedFiles;
}

fsi.SharedFile shared(String path, {String? name}) => fsi.SharedFile(
      value: path,
      name: name,
      type: fsi.SharedMediaType.FILE,
      mimeType: 'application/epub+zip',
    );

void main() {
  Stream<SharedFile> receive(Stream<List<fsi.SharedFile>> source) =>
      FlutterSharingIntentReceiver(plugin: FakePlugin(source)).sharedFiles;

  test('reads the shared file, naming it after its path if needed', () async {
    final dir = Directory.systemTemp.createTempSync();
    addTearDown(() => dir.deleteSync(recursive: true));
    final path = (File('${dir.path}/book.epub')..writeAsBytesSync([1, 2])).path;

    final files = await receive(
      Stream.fromIterable([
        [shared(path)],
        [shared(path, name: 'Real name.epub')],
      ]),
    ).toList();

    expect(files.map((f) => f.name), ['book.epub', 'Real name.epub']);
    expect(files.first.bytes, [1, 2]);
    expect(files.first.mimeType, 'application/epub+zip');
  });

  test('reports several files as one error', () {
    expect(
      receive(Stream.value([shared('a.epub'), shared('b.epub')])),
      emitsInOrder([
        emitsError(
          isA<MultipleFilesSharedException>().having((e) => e.count, 'count', 2),
        ),
        emitsDone,
      ]),
    );
  });

  test('reports a file that cannot be read', () {
    expect(
      receive(Stream.value([shared('/nowhere/book.epub')])),
      emitsError(isA<FileSystemException>()),
    );
  });

  test('stays silent on platforms without the plugin', () {
    expect(
      receive(Stream.error(MissingPluginException())),
      emitsInOrder([emitsDone]),
    );
  });
}
