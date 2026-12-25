import 'dart:typed_data';

/// Represents a file picked by the user from the device.
/// 
/// Uses bytes instead of file paths for iOS compatibility,
/// as iOS doesn't expose direct file system paths to apps.
class PickedFile {
  const PickedFile({
    required this.name,
    required this.bytes,
  });

  /// The original filename of the picked document
  final String name;

  /// The file contents as bytes
  final Uint8List bytes;
}

/// Abstract interface for picking documents from the device.
/// 
/// Platform-specific implementations will use native file pickers:
/// - Android: Storage Access Framework or MediaStore
/// - iOS: PHPickerViewController or UIDocumentPickerViewController
abstract class DocumentPicker {
  /// Pick a single EPUB file from the device.
  /// 
  /// Returns null if the user cancels the picker.
  Future<PickedFile?> pickEpub();

  /// Pick multiple EPUB files from the device.
  /// 
  /// Returns an empty list if the user cancels the picker.
  Future<List<PickedFile>> pickMultipleEpubs();
}
