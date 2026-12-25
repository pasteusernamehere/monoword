import 'package:file_picker/file_picker.dart';

import '../document_picker.dart';

/// Native implementation of DocumentPicker using the file_picker package.
/// 
/// Works on Android, iOS, and desktop platforms.
class NativeDocumentPicker implements DocumentPicker {
  @override
  Future<PickedFile?> pickEpub() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['epub'],
      withData: true, // Important for iOS compatibility
    );
    
    if (result == null || result.files.isEmpty) return null;
    
    final file = result.files.first;
    return PickedFile(
      name: file.name,
      bytes: file.bytes!, // Use bytes, not path (iOS doesn't expose paths)
    );
  }

  @override
  Future<List<PickedFile>> pickMultipleEpubs() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['epub'],
      withData: true,
      allowMultiple: true,
    );
    
    if (result == null || result.files.isEmpty) return [];
    
    return result.files.map((file) {
      return PickedFile(
        name: file.name,
        bytes: file.bytes!,
      );
    }).toList();
  }
}
