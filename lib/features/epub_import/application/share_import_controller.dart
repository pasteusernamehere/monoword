import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/shared_file_receiver.dart';
import '../../../core/platform/providers.dart';
import '../../../core/platform/implementations/flutter_sharing_intent_receiver.dart';
import '../../library/application/library_controller.dart';
import 'import_controller.dart';

/// Controller for handling shared EPUB files from other apps.
class ShareImportController extends Notifier<ShareImportState> {
  @override
  ShareImportState build() => const ShareImportState();

  SharedFileReceiver get _sharedFileReceiver => ref.watch(sharedFileReceiverProvider);
  ImportController get _importController => ref.watch(importControllerProvider);
  LibraryController get _libraryController => ref.read(libraryControllerProvider.notifier);
  
  StreamSubscription<SharedFile>? _subscription;

  ShareImportController() {
    // Initialize listening for shared files after build
    Future.microtask(() => _initialize());
  }

  /// Initialize listening for shared files.
  void _initialize() {
    // Handle cold start (app launched from share)
    _handleInitialShare();
    
    // Handle warm start (app already running, new share received)
    _subscription = _sharedFileReceiver.sharedFiles.listen(
      _onSharedFile,
      onError: _onError,
    );
  }

  Future<void> _handleInitialShare() async {
    try {
      final file = await _sharedFileReceiver.getInitialSharedFile();
      if (file != null) {
        _onSharedFile(file);
      }
    } catch (e) {
      // Handle MultipleFilesSharedException and other errors
      _onError(e);
    }
  }

  void _onSharedFile(SharedFile file) {
    // Validate file extension
    if (!file.name.toLowerCase().endsWith('.epub')) {
      state = state.copyWith(
        error: 'Only EPUB files are supported. Please share a valid EPUB file.',
      );
      return;
    }

    // Additional MIME type validation (safety net for apps that don't set correct types)
    if (file.mimeType != null && 
        !file.mimeType!.contains('epub') && 
        !file.mimeType!.contains('zip')) {
      state = state.copyWith(
        error: 'Invalid file type. Only EPUB files are supported.',
      );
      return;
    }

    // Show confirmation dialog
    state = state.copyWith(
      pendingFile: file,
      showConfirmationDialog: true,
    );
  }

  /// Handle error from shared file receiver (e.g., multiple files shared).
  void _onError(Object error) {
    String errorMessage;
    
    if (error is MultipleFilesSharedException) {
      errorMessage = error.message;
    } else {
      errorMessage = 'Failed to receive shared file: $error';
    }
    
    state = state.copyWith(error: errorMessage);
  }

  /// Confirm and import the shared file.
  Future<void> confirmImport() async {
    final file = state.pendingFile;
    if (file == null) return;

    state = state.copyWith(isImporting: true, error: null);

    try {
      // Use existing import logic but skip file picker
      final result = await _importController.importBookFromBytes(
        bytes: file.bytes,
        filename: file.name,
      );

      if (result.isSuccess) {
        // Reload the library to show the new book
        await _libraryController.loadBooks();
        
        // Reset state (this will close the dialog)
        state = const ShareImportState();
      } else {
        state = state.copyWith(
          error: result.error ?? 'Failed to import book',
          isImporting: false,
        );
      }
    } catch (e) {
      state = state.copyWith(
        error: 'Import failed: $e',
        isImporting: false,
      );
    }
  }

  /// Cancel the pending import.
  void cancelImport() {
    state = const ShareImportState();
  }

  /// Clean up resources.
  void cleanup() {
    _subscription?.cancel();
  }

  /// Debug method for testing - manually trigger file handling.
  void debugOnSharedFile(SharedFile file) {
    _onSharedFile(file);
  }

  /// Debug method for testing - show dialog with specific file.
  void debugShowDialog(String fileName) {
    state = state.copyWith(
      pendingFile: SharedFile(name: fileName, bytes: Uint8List(0)),
      showConfirmationDialog: true,
    );
  }
}

/// State for share import flow.
class ShareImportState {
  const ShareImportState({
    this.pendingFile,
    this.showConfirmationDialog = false,
    this.isImporting = false,
    this.error,
  });

  const ShareImportState.initial() : 
    pendingFile = null,
    showConfirmationDialog = false,
    isImporting = false,
    error = null;

  final SharedFile? pendingFile;
  final bool showConfirmationDialog;
  final bool isImporting;
  final String? error;

  ShareImportState copyWith({
    SharedFile? pendingFile,
    bool? showConfirmationDialog,
    bool? isImporting,
    String? error,
  }) {
    return ShareImportState(
      pendingFile: pendingFile ?? this.pendingFile,
      showConfirmationDialog: showConfirmationDialog ?? this.showConfirmationDialog,
      isImporting: isImporting ?? this.isImporting,
      error: error,
    );
  }
}

/// Provider for share import controller.
final shareImportControllerProvider = 
    NotifierProvider<ShareImportController, ShareImportState>(ShareImportController.new);