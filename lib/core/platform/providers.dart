import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import 'application_lifecycle.dart';
import 'document_picker.dart';
import 'document_storage.dart';
import 'screen_awake_service.dart';
import 'implementations/native_document_picker.dart';

/// Real implementation of DocumentStorage using the file system.
class FileSystemDocumentStorage implements DocumentStorage {
  Directory? _storageDir;

  Future<Directory> _getStorageDir() async {
    if (_storageDir != null) return _storageDir!;
    
    final appDir = await getApplicationDocumentsDirectory();
    _storageDir = Directory(p.join(appDir.path, 'epubs'));
    if (!await _storageDir!.exists()) {
      await _storageDir!.create(recursive: true);
    }
    return _storageDir!;
  }

  @override
  Future<String> saveDocument(Uint8List bytes, String filename) async {
    final storageDir = await _getStorageDir();
    
    // Generate unique storage key
    final storageKey = '${DateTime.now().millisecondsSinceEpoch}_$filename';
    final file = File(p.join(storageDir.path, storageKey));
    
    await file.writeAsBytes(bytes);
    return storageKey;
  }

  @override
  Future<Uint8List?> loadDocument(String storageKey) async {
    final storageDir = await _getStorageDir();
    
    final file = File(p.join(storageDir.path, storageKey));
    if (!await file.exists()) {
      return null;
    }
    
    return await file.readAsBytes();
  }

  @override
  Future<void> deleteDocument(String storageKey) async {
    final storageDir = await _getStorageDir();
    
    final file = File(p.join(storageDir.path, storageKey));
    if (await file.exists()) {
      await file.delete();
    }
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
/// Uses native implementation that works on Android, iOS, and desktop.
final documentPickerProvider = Provider<DocumentPicker>((ref) {
  return NativeDocumentPicker();
});

/// Riverpod provider for DocumentStorage.
/// 
/// Uses real file system storage implementation.
final documentStorageProvider = Provider<DocumentStorage>((ref) {
  return FileSystemDocumentStorage();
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
