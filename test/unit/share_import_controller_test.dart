import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:monoword/core/platform/shared_file_receiver.dart';
import 'package:monoword/core/platform/providers.dart';
import 'package:monoword/core/platform/implementations/flutter_sharing_intent_receiver.dart';
import 'package:monoword/features/epub_import/application/share_import_controller.dart';
import 'package:monoword/core/storage/database.dart';
import 'package:monoword/core/storage/database_provider.dart';

/// Mock SharedFileReceiver for testing.
class MockSharedFileReceiver implements SharedFileReceiver {
  final _controller = StreamController<SharedFile>.broadcast();
  SharedFile? initialFile;
  Object? initialError;

  @override
  Stream<SharedFile> get sharedFiles => _controller.stream;

  @override
  Future<SharedFile?> getInitialSharedFile() async {
    if (initialError != null) throw initialError!;
    return initialFile;
  }

  @override
  void dispose() {
    _controller.close();
  }

  /// Simulate a file being shared while app is running.
  void simulateSharedFile(SharedFile file) {
    _controller.add(file);
  }

  /// Simulate an error from the receiver.
  void simulateError(Object error) {
    _controller.addError(error);
  }
}

void main() {
  group('ShareImportController', () {
    late MockSharedFileReceiver mockReceiver;
    late ProviderContainer container;

    setUp(() {
      mockReceiver = MockSharedFileReceiver();
      container = ProviderContainer(
        overrides: [
          sharedFileReceiverProvider.overrideWithValue(mockReceiver),
          databaseProvider.overrideWithValue(AppDatabase.forTesting()),
        ],
      );
    });

    tearDown(() {
      container.dispose();
      mockReceiver.dispose();
    });

    test('rejects non-EPUB files with error message', () async {
      final controller = container.read(shareImportControllerProvider.notifier);

      // Simulate receiving a PDF file
      controller.debugOnSharedFile(
        SharedFile(name: 'document.pdf', bytes: Uint8List(0)),
      );

      // Wait for microtask to complete
      await Future.microtask(() {});

      final state = container.read(shareImportControllerProvider);
      expect(state.error, contains('Only EPUB files are supported'));
      expect(state.showConfirmationDialog, isFalse);
    });

    test('accepts EPUB files and shows confirmation dialog', () async {
      final controller = container.read(shareImportControllerProvider.notifier);

      // Simulate receiving an EPUB file
      controller.debugOnSharedFile(
        SharedFile(name: 'book.epub', bytes: Uint8List(0)),
      );

      // Wait for microtask to complete
      await Future.microtask(() {});

      final state = container.read(shareImportControllerProvider);
      expect(state.showConfirmationDialog, isTrue);
      expect(state.pendingFile?.name, equals('book.epub'));
      expect(state.error, isNull);
    });

    test('handles MultipleFilesSharedException with correct error message', () async {
      // Access controller to trigger initialization
      container.read(shareImportControllerProvider);

      // Wait for controller initialization (microtask in constructor)
      await Future.delayed(Duration(milliseconds: 5));

      // Simulate multiple files error
      const errorMessage = 'Multiple files shared (3 files). MonoWord only supports importing one book at a time.';
      mockReceiver.simulateError(MultipleFilesSharedException(errorMessage));

      // Wait for stream event to be processed
      await Future.delayed(Duration(milliseconds: 10));

      final state = container.read(shareImportControllerProvider);
      expect(state.error, equals(errorMessage));
      expect(state.showConfirmationDialog, isFalse);
    });

    test('cancelImport resets state to initial', () async {
      final controller = container.read(shareImportControllerProvider.notifier);

      // First show a dialog
      controller.debugOnSharedFile(
        SharedFile(name: 'book.epub', bytes: Uint8List(0)),
      );
      await Future.microtask(() {});

      var state = container.read(shareImportControllerProvider);
      expect(state.showConfirmationDialog, isTrue);

      // Cancel the import
      controller.cancelImport();

      state = container.read(shareImportControllerProvider);
      expect(state.showConfirmationDialog, isFalse);
      expect(state.pendingFile, isNull);
      expect(state.error, isNull);
    });

    test('handles cold start with initial shared file', () async {
      // Set up mock to return an EPUB file on cold start
      mockReceiver.initialFile = SharedFile(
        name: 'cold_start_book.epub',
        bytes: Uint8List(0),
      );

      // Access controller to trigger initialization
      container.read(shareImportControllerProvider);

      // Wait for initialization microtask
      await Future.delayed(Duration(milliseconds: 10));

      final state = container.read(shareImportControllerProvider);
      expect(state.showConfirmationDialog, isTrue);
      expect(state.pendingFile?.name, equals('cold_start_book.epub'));
    });

    test('handles cold start error (multiple files)', () async {
      // Set up mock to throw on cold start
      const errorMessage = 'Multiple files shared (2 files). MonoWord only supports importing one book at a time.';
      mockReceiver.initialError = MultipleFilesSharedException(errorMessage);

      // Access controller to trigger initialization
      container.read(shareImportControllerProvider);

      // Wait for initialization microtask
      await Future.delayed(Duration(milliseconds: 10));

      final state = container.read(shareImportControllerProvider);
      expect(state.error, equals(errorMessage));
      expect(state.showConfirmationDialog, isFalse);
    });

    test('state.copyWith preserves existing values when not specified', () {
      const initialState = ShareImportState(
        pendingFile: null,
        showConfirmationDialog: false,
        isImporting: false,
        error: null,
      );

      final newState = initialState.copyWith(
        pendingFile: SharedFile(name: 'test.epub', bytes: Uint8List(0)),
        showConfirmationDialog: true,
        isImporting: true,
      );

      expect(newState.pendingFile?.name, equals('test.epub'));
      expect(newState.showConfirmationDialog, isTrue);
      expect(newState.isImporting, isTrue);
      expect(newState.error, isNull);
    });
  });
}