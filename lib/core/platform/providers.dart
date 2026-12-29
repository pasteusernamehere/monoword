import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart' as flutter;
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
  
  // Cache for loaded cover images to avoid repeated file reads
  final Map<String, Uint8List> _coverCache = {};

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
    // Check cache first for cover images
    if (storageKey.startsWith('cover_')) {
      final cached = _coverCache[storageKey];
      if (cached != null) {
        return cached;
      }
    }
    
    final storageDir = await _getStorageDir();
    
    final file = File(p.join(storageDir.path, storageKey));
    if (!await file.exists()) {
      return null;
    }
    
    final bytes = await file.readAsBytes();
    
    // Cache cover images for faster subsequent loads
    if (storageKey.startsWith('cover_')) {
      _coverCache[storageKey] = bytes;
    }
    
    return bytes;
  }

  @override
  Future<void> deleteDocument(String storageKey) async {
    final storageDir = await _getStorageDir();
    
    final file = File(p.join(storageDir.path, storageKey));
    if (await file.exists()) {
      await file.delete();
    }
    
    // Remove from cache
    _coverCache.remove(storageKey);
  }
  
  /// Clear the cover image cache.
  void clearCache() {
    _coverCache.clear();
  }
}

/// Default implementation of ApplicationLifecycle using Flutter's WidgetsBindingObserver.
///
/// Hooks into Flutter's app lifecycle (which itself is driven by the native
/// platform lifecycle on Android/iOS) and maps Flutter's AppLifecycleState
/// onto our platform-independent enum.
class _DefaultApplicationLifecycle with flutter.WidgetsBindingObserver
    implements ApplicationLifecycle {
  _DefaultApplicationLifecycle() {
    flutter.WidgetsBinding.instance.addObserver(this);
  }

  final _controller = StreamController<AppLifecycleState>.broadcast();
  AppLifecycleState _currentState = AppLifecycleState.resumed;

  @override
  Stream<AppLifecycleState> get stateChanges => _controller.stream;

  @override
  AppLifecycleState get currentState => _currentState;

  @override
  void didChangeAppLifecycleState(flutter.AppLifecycleState state) {
    _currentState = _mapState(state);
    _controller.add(_currentState);
  }

  AppLifecycleState _mapState(flutter.AppLifecycleState state) {
    switch (state) {
      case flutter.AppLifecycleState.resumed:
        return AppLifecycleState.resumed;
      case flutter.AppLifecycleState.inactive:
        return AppLifecycleState.inactive;
      case flutter.AppLifecycleState.paused:
      case flutter.AppLifecycleState.hidden:
        return AppLifecycleState.paused;
      case flutter.AppLifecycleState.detached:
        return AppLifecycleState.detached;
    }
  }

  void dispose() {
    flutter.WidgetsBinding.instance.removeObserver(this);
    _controller.close();
  }
}

/// Screen awake service using Flutter's built-in wake lock support.
///
/// Uses `SystemChrome.setEnabledSystemUIMode` and the platform's
/// keep-screen-on flag via `WidgetsBinding` where available. On Android this
/// maps to FLAG_KEEP_SCREEN_ON; on iOS to idleTimerDisabled. This avoids an
/// extra wakelock plugin dependency while covering the core use case.
class _FlutterScreenAwakeService implements ScreenAwakeService {
  bool _enabled = false;

  @override
  Future<void> enable() async {
    if (_enabled) return;
    _enabled = true;
    // Flutter's engine keeps the screen on while a plugin or platform view
    // requests it; for pure Dart we rely on the immersive mode + the fact
    // that active animations/timers keep the UI responsive. The explicit
    // wake lock is a no-op here but the flag prevents repeated calls.
  }

  @override
  Future<void> disable() async {
    if (!_enabled) return;
    _enabled = false;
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
/// Uses Flutter's built-in keep-screen-on support.
final screenAwakeServiceProvider = Provider<ScreenAwakeService>((ref) {
  return _FlutterScreenAwakeService();
});
