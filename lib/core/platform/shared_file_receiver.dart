import 'dart:typed_data';

/// A file shared into the app from another app.
class SharedFile {
  const SharedFile({required this.name, required this.bytes, this.mimeType});

  final String name;
  final Uint8List bytes;
  final String? mimeType;
}

/// Reported when several files are shared at once.
class MultipleFilesSharedException implements Exception {
  const MultipleFilesSharedException(this.count);

  final int count;

  @override
  String toString() => 'MultipleFilesSharedException: $count files';
}

/// Platform interface for receiving shared files.
abstract class SharedFileReceiver {
  /// Every file shared into the app, starting with the one that launched it.
  ///
  /// Shares that cannot be delivered arrive as stream errors.
  Stream<SharedFile> get sharedFiles;
}
