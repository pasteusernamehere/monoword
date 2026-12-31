import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/providers.dart';
import '../../../core/platform/shared_file_receiver.dart';
import '../../library/application/library_controller.dart';
import 'import_controller.dart';

/// Imports EPUB files shared from other apps, after the user confirms.
class ShareImportController extends Notifier<ShareImportState> {
  @override
  ShareImportState build() {
    final subscription = ref
        .watch(sharedFileReceiverProvider)
        .sharedFiles
        .listen(_onSharedFile, onError: _onError);
    ref.onDispose(subscription.cancel);

    return const ShareImportState();
  }

  void _onSharedFile(SharedFile file) {
    // A share arriving mid-import must not replace the file being imported.
    if (state.isImporting) return;

    final mimeType = file.mimeType;
    final hasEpubType = mimeType == null ||
        mimeType.contains('epub') ||
        mimeType.contains('zip') ||
        mimeType == 'application/octet-stream';

    if (!file.name.toLowerCase().endsWith('.epub') || !hasEpubType) {
      state = const ShareImportState(
        error: 'Only EPUB files can be imported.',
      );
      return;
    }
    state = ShareImportState(pendingFile: file);
  }

  void _onError(Object error) {
    developer.log(
      'Could not receive shared file',
      name: 'ShareImportController',
      error: error,
    );
    if (state.isImporting) return;

    state = ShareImportState(
      error: switch (error) {
        MultipleFilesSharedException(:final count) =>
          '$count files were shared. Please share one EPUB file at a time.',
        _ => 'The shared file could not be read.',
      },
    );
  }

  /// Import the pending file and show it in the library.
  Future<void> confirmImport() async {
    final file = state.pendingFile;
    if (file == null || state.isImporting) return;

    state = ShareImportState(pendingFile: file, isImporting: true);
    final result = await ref
        .read(importControllerProvider)
        .importBookFromBytes(bytes: file.bytes, filename: file.name);
    if (!ref.mounted) return;

    if (result.isSuccess) {
      await ref.read(libraryControllerProvider.notifier).loadBooks();
      if (ref.mounted) state = const ShareImportState();
    } else {
      state = ShareImportState(pendingFile: file, error: result.error);
    }
  }

  /// Discard the pending file.
  void cancelImport() => state = const ShareImportState();
}

/// State of the share import flow.
class ShareImportState {
  const ShareImportState({
    this.pendingFile,
    this.isImporting = false,
    this.error,
  });

  /// The shared file waiting for confirmation, if any.
  final SharedFile? pendingFile;
  final bool isImporting;

  /// Shown in the dialog when a file is pending, otherwise as a snack bar.
  final String? error;
}

/// Provider for share import controller.
final shareImportControllerProvider =
    NotifierProvider<ShareImportController, ShareImportState>(
  ShareImportController.new,
);
