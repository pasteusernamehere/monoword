import 'dart:async';
import 'dart:typed_data';

import 'package:monoword/core/platform/document_picker.dart';
import 'package:monoword/core/platform/document_storage.dart';
import 'package:monoword/core/platform/shared_file_receiver.dart';
import 'package:wakelock_plus_platform_interface/wakelock_plus_platform_interface.dart';

/// Keeps documents in memory, using their file names as keys.
class InMemoryDocumentStorage implements DocumentStorage {
  final files = <String, Uint8List>{};

  /// Loading a document first waits for its entry here, like a slow device.
  final delays = <String, Future<void>>{};

  @override
  Future<String> saveDocument(Uint8List bytes, String filename) async {
    files[filename] = bytes;
    return filename;
  }

  @override
  Future<Uint8List?> loadDocument(String storageKey) async {
    await delays[storageKey];
    return files[storageKey];
  }

  @override
  Future<void> deleteDocument(String storageKey) async =>
      files.remove(storageKey);
}

/// Returns [file] as the user's choice; null means the picker was cancelled.
class FakeDocumentPicker implements DocumentPicker {
  PickedFile? file;

  @override
  Future<PickedFile?> pickEpub() async => file;
}

/// Delivers whatever a test adds to [controller].
class FakeSharedFileReceiver implements SharedFileReceiver {
  final controller = StreamController<SharedFile>();

  @override
  Stream<SharedFile> get sharedFiles => controller.stream;
}

/// Records whether the screen is being kept awake.
class FakeWakelock extends WakelockPlusPlatformInterface {
  bool isOn = false;

  @override
  bool get isMock => true;

  @override
  Future<void> toggle({required bool enable}) async => isOn = enable;

  @override
  Future<bool> get enabled async => isOn;
}
