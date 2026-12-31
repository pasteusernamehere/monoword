import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'document_picker.dart';
import 'document_storage.dart';
import 'implementations/file_system_document_storage.dart';
import 'implementations/flutter_sharing_intent_receiver.dart';
import 'implementations/native_document_picker.dart';
import 'shared_file_receiver.dart';

final documentPickerProvider =
    Provider<DocumentPicker>((ref) => NativeDocumentPicker());

final documentStorageProvider =
    Provider<DocumentStorage>((ref) => FileSystemDocumentStorage());

final sharedFileReceiverProvider =
    Provider<SharedFileReceiver>((ref) => FlutterSharingIntentReceiver());
