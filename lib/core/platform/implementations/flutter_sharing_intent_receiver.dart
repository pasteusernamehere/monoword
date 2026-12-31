import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_sharing_intent/flutter_sharing_intent.dart';
import 'package:flutter_sharing_intent/model/sharing_file.dart' as fsi;
import 'package:path/path.dart' as p;

import '../shared_file_receiver.dart';

/// Receives shared files through the flutter_sharing_intent plugin.
class FlutterSharingIntentReceiver implements SharedFileReceiver {
  FlutterSharingIntentReceiver({FlutterSharingIntent? plugin})
      : _plugin = plugin ?? FlutterSharingIntent.instance;

  final FlutterSharingIntent _plugin;

  @override
  Stream<SharedFile> get sharedFiles => _plugin.sharedFiles
      // Platforms without the plugin simply never receive a share.
      .handleError((_) {}, test: (e) => e is MissingPluginException)
      .asyncMap(_read);

  Future<SharedFile> _read(List<fsi.SharedFile> files) async {
    if (files.length > 1) throw MultipleFilesSharedException(files.length);

    final file = files.single;
    final path = file.value ?? '';
    return SharedFile(
      name: file.name ?? p.basename(path),
      bytes: await File(path).readAsBytes(),
      mimeType: file.mimeType,
    );
  }
}
