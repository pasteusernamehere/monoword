import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:flutter_sharing_intent/flutter_sharing_intent.dart';
import 'package:flutter_sharing_intent/model/sharing_file.dart' as fsi;

import '../shared_file_receiver.dart';

/// Exception thrown when multiple files are shared but only single files are supported.
class MultipleFilesSharedException implements Exception {
  const MultipleFilesSharedException(this.message);
  
  final String message;
  
  @override
  String toString() => message;
}

/// Implementation of SharedFileReceiver using flutter_sharing_intent plugin.
class FlutterSharingIntentReceiver implements SharedFileReceiver {
  FlutterSharingIntentReceiver() {
    _initialize();
  }

  final _controller = StreamController<SharedFile>.broadcast();
  StreamSubscription<List<fsi.SharedFile>>? _subscription;

  void _initialize() {
    // Listen for shared files while app is running
    _subscription = FlutterSharingIntent.instance.getMediaStream().listen(
      _onFilesReceived,
      onError: (error) {
        // Log error but don't crash
        developer.log('Error receiving shared files: $error', name: 'FlutterSharingIntentReceiver');
      },
    );
  }

  void _onFilesReceived(List<fsi.SharedFile> files) {
    if (files.isEmpty) return;

    // REJECT multiple file shares - only accept single files
    if (files.length > 1) {
      _controller.addError(
        MultipleFilesSharedException(
          'Multiple files shared (${files.length} files). '
          'MonoWord only supports importing one book at a time. '
          'Please share a single EPUB file.',
        ),
      );
      return;
    }

    // Process the single file
    final file = files.first;
    
    // Convert to our SharedFile model
    final sharedFile = SharedFile(
      name: file.name ?? _extractFileName(file.value ?? ''),
      bytes: File(file.value ?? '').readAsBytesSync(),
      mimeType: file.mimeType,
    );

    _controller.add(sharedFile);
  }

  String _extractFileName(String path) {
    return path.split('/').last;
  }

  @override
  Stream<SharedFile> get sharedFiles => _controller.stream;

  @override
  Future<SharedFile?> getInitialSharedFile() async {
    try {
      final files = await FlutterSharingIntent.instance.getInitialSharing();
      if (files.isEmpty) return null;

      // REJECT multiple file shares on cold start too
      if (files.length > 1) {
        throw MultipleFilesSharedException(
          'Multiple files shared (${files.length} files). '
          'MonoWord only supports importing one book at a time. '
          'Please share a single EPUB file.',
        );
      }

      // Process the single file
      final file = files.first;
      
      return SharedFile(
        name: file.name ?? _extractFileName(file.value ?? ''),
        bytes: File(file.value ?? '').readAsBytesSync(),
        mimeType: file.mimeType,
      );
    } catch (e) {
      // Re-throw MultipleFilesSharedException, ignore other errors
      if (e is MultipleFilesSharedException) rethrow;
      return null;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _controller.close();
  }
}