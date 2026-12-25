import 'package:file_picker/file_picker.dart';

import '../document_picker.dart';

/// Native implementation of DocumentPicker using the file_picker package.
/// 
/// Works on Android, iOS, and desktop platforms.
class NativeDocumentPicker implements DocumentPicker {
  @override
  Future<PickedFile?> pickEpub() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['epub'],
    );
    
    if (result.isEmpty) return null;
    
    final file = result.first;
    final bytes = await file.readAsBytes();
    
    return PickedFile(
      name: file.name,
      bytes: bytes,
    );
  }

  @override
  Future<List<PickedFile>> pickMultipleEpubs() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['epub'],
    );
    
    if (result.isEmpty) return [];
    
    final files = <PickedFile>[];
    for (final file in result) {
      final bytes = await file.readAsBytes();
      files.add(PickedFile(
        name: file.name,
        bytes: bytes,
      ));
    }
    
    return files;
  }
}
