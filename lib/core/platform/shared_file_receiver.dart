import 'dart:typed_data';

/// Represents a file received via share/intent from another app.
class SharedFile {
  const SharedFile({
    required this.name,
    required this.bytes,
    this.mimeType,
  });

  /// The original filename of the shared document
  final String name;

  /// The file contents as bytes
  final Uint8List bytes;

  /// Optional MIME type from the sharing app
  final String? mimeType;
}

/// Abstract interface for receiving files shared from other apps.
///
/// Platform-specific implementations will use:
/// - Android: ACTION_SEND intent via flutter_sharing_intent
/// - iOS: Share Extension via flutter_sharing_intent
abstract class SharedFileReceiver {
  /// Stream of files shared while the app is running (warm start).
  Stream<SharedFile> get sharedFiles;

  /// Get the file that caused a cold start (app launched from share).
  /// Returns null if no file was shared.
  Future<SharedFile?> getInitialSharedFile();

  /// Clean up resources (cancel subscriptions, etc.).
  void dispose();
}