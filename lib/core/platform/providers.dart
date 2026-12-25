import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'application_lifecycle.dart';
import 'document_picker.dart';
import 'document_storage.dart';
import 'screen_awake_service.dart';

/// Default no-op implementation of DocumentPicker for development.
/// 
/// TODO: Replace with platform-specific implementations in Phase 3.
class _NoOpDocumentPicker implements DocumentPicker {
  @override
  Future<PickedFile?> pickEpub() async {
    // No-op for now - will be implemented with file_picker in Phase 3
    return null;
  }

  @override
  Future<List<PickedFile>> pickMultipleEpubs() async {
    // No-op for now - will be implemented with file_picker in Phase 3
    return [];
  }
}

/// Default no-op implementation of DocumentStorage for development.
/// 
/// TODO: Replace with real implementation using path_provider in Phase 3.
class _NoOpDocumentStorage implements DocumentStorage {
  @override
  Future<String> saveDocument(Uint8List bytes, String filename) async {
    // No-op for now - will be implemented in Phase 3
    return 'noop_${DateTime.now().millisecondsSinceEpoch}';
  }

  @override
  Future<Uint8List?> loadDocument(String storageKey) async {
    // No-op for now - will be implemented in Phase 3
    return null;
  }

  @override
  Future<void> deleteDocument(String storageKey) async {
    // No-op for now - will be implemented in Phase 3
  }
}

/// Default implementation of ApplicationLifecycle using Flutter's WidgetsBindingObserver.
/// 
/// TODO: Enhance with platform-specific lifecycle handling in Phase 5.
class _DefaultApplicationLifecycle implements ApplicationLifecycle {
  final _controller = StreamController<AppLifecycleState>.broadcast();
  
  @override
  Stream<AppLifecycleState> get stateChanges => _controller.stream;

  @override
  AppLifecycleState get currentState => AppLifecycleState.resumed;
}

/// Default no-op implementation of ScreenAwakeService for development.
/// 
/// TODO: Replace with platform-specific implementations using wakelock plugin in Phase 4.
class _NoOpScreenAwakeService implements ScreenAwakeService {
  @override
  Future<void> enable() async {
    // No-op for now - will be implemented in Phase 4
  }

  @override
  Future<void> disable() async {
    // No-op for now - will be implemented in Phase 4
  }
}

/// Riverpod provider for DocumentPicker.
/// 
/// Override this provider with platform-specific implementations.
final documentPickerProvider = Provider<DocumentPicker>((ref) {
  return _NoOpDocumentPicker();
});

/// Riverpod provider for DocumentStorage.
/// 
/// Override this provider with real implementation using path_provider.
final documentStorageProvider = Provider<DocumentStorage>((ref) {
  return _NoOpDocumentStorage();
});

/// Riverpod provider for ApplicationLifecycle.
/// 
/// Override this provider with platform-specific lifecycle handling.
final applicationLifecycleProvider = Provider<ApplicationLifecycle>((ref) {
  return _DefaultApplicationLifecycle();
});

/// Riverpod provider for ScreenAwakeService.
/// 
/// Override this provider with platform-specific wakelock implementation.
final screenAwakeServiceProvider = Provider<ScreenAwakeService>((ref) {
  return _NoOpScreenAwakeService();
});
