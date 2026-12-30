# Share-to-Import Feature Design

**Date:** 2026-12-30  
**Status:** Approved for implementation  
**Author:** AI Agent (brainstormed with Scott Morton)

## Intent and Why

Android users want to share EPUB files from other apps (file managers, email clients, download managers) directly into MonoWord without manually navigating through the file picker. This creates a second import method alongside the existing UI-based import, making book acquisition more convenient.

The feature should:
- Allow users to share any file to MonoWord from Android's share sheet
- Automatically validate that the shared file is an EPUB
- Show an import confirmation dialog before adding the book
- Display clear error messages when non-EPUB files are shared
- Work on both Android and iOS platforms

## Goals

1. **Seamless integration:** Users can share files from any app and MonoWord appears in the share sheet
2. **Strict EPUB validation:** Only accept valid EPUB files, reject everything else with clear feedback
3. **User confirmation:** Show a dialog asking "Import this book?" before adding to library
4. **Cross-platform support:** Implement for both Android (ACTION_SEND intent) and iOS (Share Extension)
5. **Consistent UX:** Match the existing import flow's error handling and success patterns

## Non-Goals

1. **Batch imports:** Only process one file per share action - explicitly reject multiple file shares with error message
2. **Background processing:** Import happens immediately when user confirms, not queued for later
3. **Auto-import without confirmation:** User must explicitly confirm before book is added
4. **Return-to-sender navigation:** After import, navigate to library (standard behavior), don't try to return to sender app

## Anti-Goals

1. **Silent failures:** Never fail silently - always show error feedback for invalid files
2. **Complex file handling:** Don't attempt to convert or repair non-EPUB files
3. **Multiple file support:** Don't try to handle multiple files from a single share action

## Constraints

### Technical Constraints
- Must use Flutter's existing architecture (Riverpod, go_router)
- Cannot break existing UI-based import flow
- Must work with current `epub_pro` parser for validation
- iOS Share Extension requires Swift Package Manager setup (Flutter 3.41+)
- Android requires intent-filter in AndroidManifest.xml (can use automatic setup command)
- Requires Flutter 3.41+, Dart 3.11+, iOS 13+ for flutter_sharing_intent compatibility

### Platform Constraints
- **Android:** Use ACTION_SEND intent with MIME type filtering
- **iOS:** Requires Share Extension target and App Group configuration
- Both platforms need proper file handling (content URIs on Android, file URLs on iOS)

## Approaches Considered

### Approach 1: flutter_sharing_intent Package (CHOSEN)

**What it is:** Modern Flutter plugin that abstracts platform-specific share handling into a simple Dart API with automatic setup tools.

**How it works:**
- **Android:** Adds intent-filter for ACTION_SEND to MainActivity via `dart run flutter_sharing_intent:setup` command, plugin extracts file from intent
- **iOS:** Creates Share Extension that receives shared content and passes to main app via App Group using Swift Package Manager
- Provides `getMediaStream()` for both cold start and warm start in a single stream
- Version 3.1.1 (requires Flutter 3.41+, Dart 3.11+, iOS 13+)

**Pros:**
- Modern implementation with automatic Android setup command
- Handles both platforms with minimal native code
- Manages file copying from temporary locations automatically
- Active maintenance (version 3.1.1 as of December 2026)
- Single stream API for all sharing events
- Built-in support for multiple share targets on Android

**Cons:**
- Adds dependency on third-party package
- iOS Share Extension requires additional Xcode configuration with Swift Package Manager
- Newer package (though well-maintained)

### Approach 2: receive_sharing_intent Package

**What it is:** Well-maintained Flutter plugin that abstracts platform-specific share handling into a simple Dart API.

**How it works:**
- **Android:** Adds intent-filter for ACTION_SEND to MainActivity, plugin extracts file from intent
- **iOS:** Creates Share Extension that receives shared content and passes to main app via App Group
- Provides `getInitialMedia()` for cold start and `getMediaStream()` for warm start (two separate APIs)

**Pros:**
- Mature package with good documentation
- Handles both platforms with minimal native code
- Manages file copying from temporary locations automatically
- Active maintenance (version 1.9.0)

**Cons:**
- Older API design with separate methods for cold/warm start
- Less modern implementation compared to flutter_sharing_intent
- No automatic setup command for Android

### Approach 3: Custom Platform Channels

**What it is:** Write custom Kotlin code for Android and Swift code for iOS to handle intents/share extensions directly.

**How it works:**
- **Android:** Extend MainActivity to override `configureFlutterEngine()`, add MethodChannel to receive intent data
- **iOS:** Create Share Extension with custom Swift code, communicate via App Group and NotificationCenter
- Pass file paths/URIs through platform channels to Dart code

**Pros:**
- Full control over behavior
- No additional dependencies
- Can optimize for specific use case

**Cons:**
- Significant native code to write and maintain
- More complex iOS Share Extension setup
- Higher risk of bugs in platform-specific code
- More time to implement

## Chosen Approach: flutter_sharing_intent

**Rationale:** 
- Modern API design with single stream for all sharing events
- Automatic Android setup reduces manual configuration errors
- Active maintenance and recent updates (v3.1.1, December 2026)
- Swift Package Manager support for iOS (modern approach)
- Good balance of simplicity, reliability, and cross-platform support

## Implementation Design

### Architecture Overview

The design follows the existing platform abstraction pattern (like `DocumentPicker` and `DocumentStorage`) to keep the plugin implementation isolated behind a service interface. This makes the app testable and allows swapping implementations if needed.

```
┌─────────────────────────────────────────────────────────────┐
│                    Flutter App                              │
│  ┌───────────────────────────────────────────────────────┐  │
│  │      ShareImportController (Riverpod)                 │  │
│  │  - Uses SharedFileReceiver service                    │  │
│  │  - Validates file type                                │  │
│  │  - Triggers import flow                               │  │
│  └───────────────────────────────────────────────────────┘  │
│                          ↓                                   │
│  ┌───────────────────────────────────────────────────────┐  │
│  │      ImportConfirmationDialog (Widget)                │  │
│  │  - Shows file name and size                           │  │
│  │  - "Import" / "Cancel" buttons                        │  │
│  └───────────────────────────────────────────────────────┘  │
│                          ↓                                   │
│  ┌───────────────────────────────────────────────────────┐  │
│  │         Existing ImportController                     │  │
│  │  - Saves to storage                                   │  │
│  │  - Parses EPUB                                        │  │
│  │  - Inserts into database                              │  │
│  └───────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────┘
                          ↑
┌─────────────────────────────────────────────────────────────┐
│           Service Interface Layer (Dart)                    │
│  ┌───────────────────────────────────────────────────────┐  │
│  │  abstract class SharedFileReceiver                    │  │
│  │  - Stream<SharedFile> get sharedFiles                 │  │
│  │  - Future<SharedFile?> getInitialSharedFile()         │  │
│  └───────────────────────────────────────────────────────┘  │
│                          ↑                                   │
│  ┌───────────────────────────────────────────────────────┐  │
│  │  FlutterSharingIntentReceiver (implementation)        │  │
│  │  - Wraps flutter_sharing_intent plugin                │  │
│  └───────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────┘
                          ↑
┌─────────────────────────────────────────────────────────────┐
│              Platform Layer (Native)                        │
│  Android: ACTION_SEND intent → MainActivity                 │
│  iOS: Share Extension → App Group → Main App                │
└─────────────────────────────────────────────────────────────┘
```

### Components to Implement

#### 1. Dependencies (pubspec.yaml)

Add `flutter_sharing_intent: ^3.1.1` to dependencies.

**Note:** This package requires Flutter 3.41+ and Dart 3.11+. The current project uses SDK ^3.14.4, so this is compatible.

#### 2. Android Configuration

**Option A: Automatic Setup (Recommended)**

Run the automatic setup command:
```bash
dart run flutter_sharing_intent:setup
```

This command automatically patches `AndroidManifest.xml` with the necessary intent-filters.

**Option B: Manual Configuration**

If you prefer to edit files manually, add these intent-filters to `android/app/src/main/AndroidManifest.xml`:

```xml
<activity android:name=".MainActivity">
    <!-- Existing intent-filter for LAUNCHER -->
    
    <!-- NEW: Receive shared files (any type) -->
    <intent-filter>
        <action android:name="android.intent.action.SEND" />
        <category android:name="android.intent.category.DEFAULT" />
        <data android:mimeType="*/*" />
    </intent-filter>
    
    <!-- NEW: Receive multiple shared files -->
    <intent-filter>
        <action android:name="android.intent.action.SEND_MULTIPLE" />
        <category android:name="android.intent.category.DEFAULT" />
        <data android:mimeType="*/*" />
    </intent-filter>
</activity>
```

**Note:** We'll use `*/*` MIME type to ensure MonoWord appears in the share sheet for all file types, then validate at runtime that it's actually an EPUB. This is more reliable than filtering by `application/epub+zip` because:
- Some apps don't set correct MIME types
- Users might rename files with wrong extensions
- File could be corrupted or malformed
- Runtime validation provides better error messages

The plugin automatically handles file copying from temporary locations to app cache.

#### 3. iOS Configuration

**Share Extension setup:**
1. Create new Share Extension target in Xcode
2. Configure App Group (e.g., `group.com.rsvpreader.app`)
3. Add `NSExtension` configuration to Info.plist:
   - Extension kind: `com.apple.share-services`
   - MIME types: `public.epub` or custom UTI for EPUB
4. Update main app's entitlements to include App Group

**Info.plist additions:**
```xml
<key>CFBundleDocumentTypes</key>
<array>
    <dict>
        <key>CFBundleTypeName</key>
        <string>EPUB Book</string>
        <key>LSItemContentTypes</key>
        <array>
            <string>org.epub</string>
        </array>
    </dict>
</array>
<key>LSSupportsOpeningDocumentsInPlace</key>
<false/>
```

#### 4. Dart Implementation

**New file: `lib/core/platform/shared_file_receiver.dart`**

Define the service interface following the existing platform abstraction pattern:

```dart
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
```

**New file: `lib/core/platform/implementations/flutter_sharing_intent_receiver.dart`**

Implement the interface using flutter_sharing_intent:

```dart
import 'dart:async';
import 'dart:io';

import 'package:flutter_sharing_intent/flutter_sharing_intent.dart';

import '../shared_file_receiver.dart';

/// Implementation of SharedFileReceiver using flutter_sharing_intent plugin.
class FlutterSharingIntentReceiver implements SharedFileReceiver {
  FlutterSharingIntentReceiver() {
    _initialize();
  }

  final _controller = StreamController<SharedFile>.broadcast();
  StreamSubscription<List<SharedFile>>? _subscription;

  void _initialize() {
    // Listen for shared files while app is running
    _subscription = FlutterSharingIntent.instance.getMediaStream().listen(
      _onFilesReceived,
      onError: (error) {
        // Log error but don't crash
        print('Error receiving shared files: $error');
      },
    );
  }

  void _onFilesReceived(List<SharedFile> files) {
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
      name: file.name ?? _extractFileName(file.path),
      bytes: File(file.path).readAsBytesSync(),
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
      final files = await FlutterSharingIntent.instance.getInitialMedia();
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
        name: file.name ?? _extractFileName(file.path),
        bytes: File(file.path).readAsBytesSync(),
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

/// Exception thrown when multiple files are shared but only single files are supported.
class MultipleFilesSharedException implements Exception {
  const MultipleFilesSharedException(this.message);
  
  final String message;
  
  @override
  String toString() => message;
}
```

**New file: `lib/core/platform/providers.dart` (modify existing)**

Add provider for the shared file receiver:

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'shared_file_receiver.dart';
import 'implementations/flutter_sharing_intent_receiver.dart';

/// Provider for the shared file receiver.
///
/// Uses flutter_sharing_intent implementation by default.
/// Can be overridden in tests with a mock implementation.
final sharedFileReceiverProvider = Provider<SharedFileReceiver>((ref) {
  final receiver = FlutterSharingIntentReceiver();
  
  // Ensure cleanup when provider is disposed
  ref.onDispose(() {
    receiver.dispose();
  });
  
  return receiver;
});
```

**New file: `lib/features/epub_import/application/share_import_controller.dart`**

```dart
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/shared_file_receiver.dart';
import 'import_controller.dart';

/// Controller for handling shared EPUB files from other apps.
class ShareImportController extends StateNotifier<ShareImportState> {
  ShareImportController({
    required this.sharedFileReceiver,
    required this.importController,
  }) : super(const ShareImportState()) {
    _initialize();
  }

  final SharedFileReceiver sharedFileReceiver;
  final ImportController importController;
  StreamSubscription<SharedFile>? _subscription;

  /// Initialize listening for shared files.
  void _initialize() {
    // Handle cold start (app launched from share)
    _handleInitialShare();
    
    // Handle warm start (app already running, new share received)
    _subscription = sharedFileReceiver.sharedFiles.listen(
      _onSharedFile,
      onError: _onError,
    );
  }

  Future<void> _handleInitialShare() async {
    try {
      final file = await sharedFileReceiver.getInitialSharedFile();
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
      final result = await importController.importBookFromBytes(
        bytes: file.bytes,
        filename: file.name,
      );

      if (result.isSuccess) {
        state = ShareImportState.initial(); // Reset state
        // Navigate to library or show success message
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
    state = ShareImportState.initial();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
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
    StateNotifierProvider<ShareImportController, ShareImportState>((ref) {
  return ShareImportController(
    sharedFileReceiver: ref.watch(sharedFileReceiverProvider),
    importController: ref.watch(importControllerProvider),
  );
});
```

**New file: `lib/features/epub_import/presentation/share_import_dialog.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../application/share_import_controller.dart';

/// Dialog shown when user shares an EPUB file to MonoWord.
class ShareImportDialog extends ConsumerWidget {
  const ShareImportDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(shareImportControllerProvider);
    final controller = ref.read(shareImportControllerProvider.notifier);

    if (!state.showConfirmationDialog || state.pendingFile == null) {
      return const SizedBox.shrink();
    }

    final fileName = state.pendingFile!.path.split('/').last;

    return AlertDialog(
      title: const Text('Import Book?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('You shared: $fileName'),
          const SizedBox(height: 8),
          if (state.isImporting) ...[
            const LinearProgressIndicator(),
            const SizedBox(height: 8),
            const Text('Importing...'),
          ],
          if (state.error != null) ...[
            const SizedBox(height: 8),
            Text(
              state.error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: state.isImporting ? null : () => controller.cancelImport(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: state.isImporting ? null : () => controller.confirmImport(),
          child: const Text('Import'),
        ),
      ],
    );
  }
}
```

**Modify: `lib/features/epub_import/application/import_controller.dart`**

Add new method to support importing from bytes (skipping file picker):

```dart
/// Import a book from bytes (used by share-to-import feature).
Future<ImportResult> importBookFromBytes({
  required Uint8List bytes,
  required String filename,
}) async {
  try {
    // Step 1: Save to storage
    final storageKey = await _documentStorage.saveDocument(bytes, filename);

    // Step 2: Parse EPUB
    final book = await _parserService.parse(bytes);

    // Step 3: Save cover image if present
    String? coverImagePath;
    if (book.coverImageBytes != null) {
      try {
        coverImagePath = await _saveCoverImage(
          book.coverImageBytes!,
          storageKey,
        );
      } catch (e) {
        developer.log('Failed to save cover image: $e', 
            name: 'ImportController', error: e);
      }
    }

    // Step 4: Insert into database
    await _database.insertBook(
      BooksCompanion.insert(
        title: book.title,
        author: Value(book.author),
        storageKey: storageKey,
        coverImagePath: Value(coverImagePath),
        coverImageBytes: Value(book.coverImageBytes),
      ),
    );

    return ImportResult(isSuccess: true, book: book, storageKey: storageKey);
  } catch (e, stackTrace) {
    developer.log('Import failed with error: $e', 
        name: 'ImportController', error: e, stackTrace: stackTrace);
    
    return ImportResult(isSuccess: false, error: 'Import failed: $e');
  }
}
```

**Modify: `lib/app/router.dart` or `lib/main.dart`**

Add dialog listener at app root level:

```dart
// In MonoWordApp build method or a wrapper widget
ref.listen(shareImportControllerProvider, (previous, next) {
  if (next.showConfirmationDialog && context.mounted) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const ShareImportDialog(),
    );
  }
});
```

#### 5. Update About Screen Open Source Disclosure

**File: `lib/features/settings/presentation/about_screen.dart`**

The app uses Flutter's built-in `showLicensePage()` which automatically includes licenses from all dependencies. However, we should verify that `flutter_sharing_intent` and its transitive dependencies are properly disclosed.

**Action Items:**
1. **Verify license disclosure:** After adding `flutter_sharing_intent`, run the app and navigate to Settings → About → View Open Source Licenses
2. **Check for missing licenses:** Ensure all new dependencies appear in the license page
3. **Update copyright year if needed:** Currently shows "Copyright (c) 2026" - verify this is correct
4. **Test on both platforms:** License page should work identically on Android and iOS

**No code changes expected** - Flutter's `showLicensePage()` automatically discovers licenses from `pubspec.lock`. This is a verification step to ensure compliance.

**If licenses are missing:**
- Check if `flutter_sharing_intent` has a LICENSE file in its package
- Verify the package is properly declared in `pubspec.yaml`
- Run `flutter pub get` to regenerate lock file
- If still missing, manually add license text to the About screen

#### 6. Update Crystalline Knowledge Base

**Domain:** `programming` (MonoWord project knowledge)  
**Location:** `monofocus/` folder structure

After implementation is complete, capture the following knowledge:

**Engram 1: Share-to-Import Feature Implementation**
```yaml
type: engram
title: "Share-to-Import Feature - flutter_sharing_intent Integration"
permalink: monofocus/implementation-plans/share-to-import-feature---flutter-sharing-intent
tags: [monoword, share-intent, android, ios, feature-implementation]
status: stable
recorded_at: 2026-12-30

content: |
  # Share-to-Import Feature Implementation
  
  **Date:** December 30, 2026  
  **Feature:** Allow users to share EPUB files from other apps directly into MonoWord
  
  ## Overview
  Added second import method (alongside UI file picker) using Android's ACTION_SEND intent and iOS Share Extension via flutter_sharing_intent package.
  
  ## Key Decisions
  - **Package:** flutter_sharing_intent v3.1.1 (modern API, automatic setup, SPM support)
  - **Architecture:** Service interface pattern (SharedFileReceiver) isolates plugin dependency
  - **Validation:** Runtime EPUB validation (accept all MIME types, check extension in Dart)
  - **UX:** Confirmation dialog before import, navigate to library after success
  
  ## Implementation Details
  
  ### Service Interface Pattern
  Created `SharedFileReceiver` abstract class following existing platform abstraction pattern:
  - `lib/core/platform/shared_file_receiver.dart` - interface definition
  - `lib/core/platform/implementations/flutter_sharing_intent_receiver.dart` - plugin wrapper
  - `lib/core/platform/providers.dart` - Riverpod provider with auto-dispose
  
  ### Controller Logic
  `ShareImportController` (StateNotifier) handles:
  - Cold start: `getInitialSharedFile()` for app launched from share
  - Warm start: Stream subscription for ongoing shares
  - Validation: Check `.epub` extension, show error for other files
  - Import: Reuses existing `ImportController.importBookFromBytes()` method
  
  ### Platform Configuration
  **Android:**
  - Automatic setup: `dart run flutter_sharing_intent:setup`
  - Or manual: Add ACTION_SEND and SEND_MULTIPLE intent-filters to AndroidManifest.xml
  - MIME type: `*/*` (accept all, validate at runtime)
  
  **iOS:**
  - Share Extension target with Swift Package Manager
  - App Group configuration for file sharing
  - Info.plist: CFBundleDocumentTypes for EPUB UTI
  
  ## Testing Strategy
  - Unit tests: ShareImportController state transitions, validation logic
  - Widget tests: ShareImportDialog rendering, button interactions
  - Integration tests: End-to-end flow with mocked shared files
  - Manual testing: Share from file managers, email, download apps on real devices
  
  ## Files Modified/Created
  **New:**
  - `lib/core/platform/shared_file_receiver.dart`
  - `lib/core/platform/implementations/flutter_sharing_intent_receiver.dart`
  - `lib/features/epub_import/application/share_import_controller.dart`
  - `lib/features/epub_import/presentation/share_import_dialog.dart`
  
  **Modified:**
  - `pubspec.yaml` (added flutter_sharing_intent dependency)
  - `lib/core/platform/providers.dart` (added sharedFileReceiverProvider)
  - `lib/features/epub_import/application/import_controller.dart` (added importBookFromBytes method)
  - `android/app/src/main/AndroidManifest.xml` (intent-filters)
  - `ios/Runner/Info.plist` (document types)
  - Created iOS Share Extension target
  
  ## Lessons Learned
  - Service interface pattern keeps plugin dependencies isolated and testable
  - Runtime validation more reliable than MIME type filtering (many apps don't set correct types)
  - flutter_sharing_intent's automatic setup command reduces configuration errors
  - Single stream API simplifies cold/warm start handling vs older packages
  
  ## Related Knowledge
  - [[monofocus/architecture-decisions/monoword-architecture-refactor---dead-code-removal-and-quality-improvements-dec-30-2026]]
  - [[monofocus/patterns/monoword-code-quality-patterns---navigation-statistics-and-theme-management]]
  - [[monofocus/implementation-plans/rsvp-epub-speed-reader---implementation-plan]]
```

**Engram 2: Platform Abstraction Pattern for Share Handling**
```yaml
type: engram
title: "Platform Abstraction Pattern - SharedFileReceiver Service Interface"
permalink: monofocus/patterns/platform-abstraction-pattern---shared-file-receiver-service-interface
tags: [monoword, architecture, patterns, platform-abstraction, dependency-inversion]
status: stable
recorded_at: 2026-12-30

content: |
  # Platform Abstraction Pattern - SharedFileReceiver
  
  **Established:** December 30, 2026  
  **Status:** Active pattern for platform-specific features
  
  ## Pattern Overview
  Follow the existing platform abstraction pattern (DocumentPicker, DocumentStorage) to isolate third-party plugins behind service interfaces.
  
  ## Structure
  
  ### 1. Service Interface (Abstract)
  ```dart
  // lib/core/platform/shared_file_receiver.dart
  abstract class SharedFileReceiver {
    Stream<SharedFile> get sharedFiles;
    Future<SharedFile?> getInitialSharedFile();
    void dispose();
  }
  ```
  
  ### 2. Implementation (Plugin Wrapper)
  ```dart
  // lib/core/platform/implementations/flutter_sharing_intent_receiver.dart
  class FlutterSharingIntentReceiver implements SharedFileReceiver {
    // Wraps flutter_sharing_intent plugin
    // Converts plugin types to app domain types
  }
  ```
  
  ### 3. Provider (Dependency Injection)
  ```dart
  // lib/core/platform/providers.dart
  final sharedFileReceiverProvider = Provider<SharedFileReceiver>((ref) {
    final receiver = FlutterSharingIntentReceiver();
    ref.onDispose(() => receiver.dispose());
    return receiver;
  });
  ```
  
  ### 4. Consumer (Controller/Widget)
  ```dart
  // Uses service without knowing about plugin
  class ShareImportController {
    ShareImportController({required SharedFileReceiver sharedFileReceiver});
  }
  ```
  
  ## Benefits
  - **Testability:** Mock implementation for unit tests
  - **Maintainability:** Swap plugins without changing business logic
  - **Isolation:** Plugin dependency confined to one file
  - **Consistency:** Matches existing DocumentPicker/DocumentStorage pattern
  
  ## When to Use
  Apply this pattern when:
  - Adding platform-specific features (share, camera, location, etc.)
  - Integrating third-party plugins that may change
  - Need to test features without platform dependencies
  - Building features that work across multiple platforms
  
  ## Related Patterns
  - [[monofocus/patterns/monoword-code-quality-patterns---navigation-statistics-and-theme-management]]
```

**Engram 3: Open Source License Compliance Verification**
```yaml
type: engram
title: "Open Source License Disclosure Verification Process"
permalink: monofocus/processes/open-source-license-disclosure-verification
tags: [monoword, licensing, compliance, open-source, about-screen]
status: stable
recorded_at: 2026-12-30

content: |
  # Open Source License Disclosure Verification
  
  **Process:** December 30, 2026  
  **Applies to:** All dependency additions to MonoWord
  
  ## Verification Steps
  
  ### 1. Automatic Discovery
  Flutter's `showLicensePage()` automatically discovers licenses from `pubspec.lock`:
  ```dart
  showLicensePage(
    context: context,
    applicationName: 'MonoWord',
    applicationVersion: '1.0.0',
    // ... other params
  );
  ```
  
  ### 2. Manual Verification Checklist
  After adding any dependency:
  - [ ] Run app and navigate to Settings → About → View Open Source Licenses
  - [ ] Verify new package appears in license list
  - [ ] Check license text is complete and accurate
  - [ ] Test on both Android and iOS (license page should work identically)
  
  ### 3. Troubleshooting Missing Licenses
  If a package doesn't appear:
  1. Verify package has LICENSE file in its repository
  2. Check package is properly declared in `pubspec.yaml`
  3. Run `flutter pub get` to regenerate lock file
  4. Clear build cache: `flutter clean`
  5. Rebuild: `flutter run`
  
  ### 4. Manual License Addition (Last Resort)
  If automatic discovery fails:
  - Add license text manually to About screen
  - Create custom license dialog
  - Document why automatic discovery failed
  
  ## Current Dependencies with Share Functionality
  - **flutter_sharing_intent** v3.1.1 - Apache 2.0 license
  - Transitive dependencies automatically included by Flutter
  
  ## Compliance Notes
  - MIT License (MonoWord) requires attribution for all dependencies
  - Flutter's built-in license page satisfies attribution requirement
  - No additional manual work needed if automatic discovery works
  - Verify before each release that all licenses are present
  
  ## Related Knowledge
  - [[monofocus/implementation-plans/share-to-import-feature---flutter-sharing-intent]]
```

**Update Existing Engrams:**
- Update `monofocus/implementation-plans/rsvp-epub-speed-reader---implementation-plan` to mention share-to-import as second import method
- Add link from `monofocus/documentation/rsvp-reader-documentation-archive---user-guide-and-architecture` to new share-to-import documentation

#### 7. Testing Strategy

**Unit tests:**
- Test `ShareImportController` state transitions
- Test file validation logic
- Test error handling for invalid files

**Widget tests:**
- Test `ShareImportDialog` renders correctly
- Test button interactions (confirm/cancel)
- Test loading state during import

**Integration tests:**
- Test end-to-end flow with mocked shared file
- Test error cases (non-EPUB file, corrupted EPUB)
- Test navigation after successful import

**Manual testing on devices:**
- Android: Share EPUB from file manager, email, download app
- iOS: Share from Files app, Safari, Mail
- Test both cold start (app not running) and warm start (app already open)
- Test with various EPUB files of different sizes

### Error Handling

| Scenario | User Experience | Implementation |
|----------|----------------|----------------|
| Non-EPUB file shared | Snackbar: "Only EPUB files are supported" | Check file extension before showing dialog |
| Multiple files shared | Snackbar: "Multiple files shared (N files). MonoWord only supports importing one book at a time. Please share a single EPUB file." | Throw MultipleFilesSharedException in receiver, catch in controller |
| Corrupted EPUB | Dialog shows error: "Failed to parse EPUB file" | Catch parser exception, display in dialog |
| Import fails | Dialog stays open with error message | Show error state in dialog, allow retry |
| User cancels | Dialog closes, no action taken | Call `cancelImport()` to reset state |

### File Structure

```
lib/
├── core/
│   └── platform/
│       ├── shared_file_receiver.dart (new - service interface)
│       ├── providers.dart (modified - add sharedFileReceiverProvider)
│       └── implementations/
│           └── flutter_sharing_intent_receiver.dart (new - plugin wrapper)
├── features/
│   └── epub_import/
│       ├── application/
│       │   ├── import_controller.dart (modified)
│       │   ├── epub_parser_service.dart (unchanged)
│       │   └── share_import_controller.dart (new)
│       └── presentation/
│           ├── import_test_screen.dart (unchanged)
│           └── share_import_dialog.dart (new)
├── app/
│   └── router.dart (modified to add dialog listener)
└── main.dart (may need modification for initialization)

android/app/src/main/
├── AndroidManifest.xml (modified - can use automatic setup command)
└── kotlin/com/rsvpreader/app/
    └── MainActivity.kt (unchanged - plugin handles it)

ios/
├── Runner/
│   ├── Info.plist (modified)
│   └── AppDelegate.swift (possibly modified)
└── Share Extension/ (new target)
    ├── Info.plist
    └── ShareViewController.swift
```

## What's Left to the Builder

1. **Exact iOS Share Extension configuration:** Will need to test in Xcode and adjust based on actual behavior
2. **MIME type handling:** May need to handle cases where MIME type is missing or incorrect
3. **File path resolution:** Android content URIs vs file paths may need special handling
4. **Error message refinement:** Test with real users and refine error messages based on feedback
5. **Loading states:** Determine if we need additional loading indicators beyond the dialog progress bar
6. **Cleanup logic:** Ensure temporary files are cleaned up after import (plugin should handle this)

## Success Criteria

1. ✅ User can share EPUB from Android file manager and MonoWord appears in share sheet
2. ✅ User can share EPUB from iOS Files app and MonoWord appears in share sheet
3. ✅ Sharing non-EPUB file shows clear error message
4. ✅ Sharing multiple files shows clear error message: "Multiple files shared (N files). MonoWord only supports importing one book at a time."
5. ✅ Import confirmation dialog appears with correct file name
6. ✅ Successful import adds book to library and navigates to library screen
7. ✅ Failed import shows error in dialog without closing it
8. ✅ Cancel button closes dialog without importing
9. ✅ All existing tests continue to pass
10. ✅ New tests cover share-to-import functionality including multiple file rejection
11. ✅ `flutter analyze` reports no issues

## Risks and Mitigations

| Risk | Impact | Mitigation |
|------|--------|------------|
| iOS Share Extension setup complexity | High | Follow official Flutter documentation, test early |
| receive_sharing_intent package bugs | Medium | Pin to specific version, have fallback to custom implementation |
| File permission issues on Android | Medium | Use plugin's built-in file copying, test on multiple devices |
| Large EPUB files cause memory issues | Low | Existing parser already handles lazy loading |
| User confusion about which app to use | Low | Clear error messages, good documentation |

## References

- [flutter_sharing_intent package](https://pub.dev/packages/flutter_sharing_intent)
- [Flutter Deep Linking Documentation](https://docs.flutter.dev/cookbook/navigation/set-up-app-links)
- [iOS Share Extension Guide](https://developer.apple.com/documentation/shareextensions/uiexsharecontrollerclass)
- [Android Intent Filters](https://developer.android.com/guide/components/intents-filters)
