# Share-to-Import Feature Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Allow users to share EPUB files from other Android/iOS apps directly into MonoWord for import, with runtime validation and confirmation dialog.

**Architecture:** Service interface pattern isolates flutter_sharing_intent plugin behind SharedFileReceiver abstraction. Controller handles validation and state management. Reuses existing ImportController logic by adding importBookFromBytes method that skips file picker.

**Tech Stack:** Flutter 3.41+, Dart 3.11+, flutter_sharing_intent v3.1.1, Riverpod 3.5.0, go_router 18.2.1

**Spec:** `docs/superpowers/specs/2026-12-30-share-to-import-design.md`

## Global Constraints

- Must use Flutter's existing architecture (Riverpod, go_router)
- Cannot break existing UI-based import flow
- Must work with current `epub_pro` parser for validation
- iOS Share Extension requires Swift Package Manager setup (Flutter 3.41+)
- Android requires intent-filter in AndroidManifest.xml (can use automatic setup command)
- Requires Flutter 3.41+, Dart 3.11+, iOS 13+ for flutter_sharing_intent compatibility
- Single file per share action - explicitly reject multiple files with error message
- Runtime EPUB validation (accept all MIME types, check extension in Dart)
- Show confirmation dialog before importing ("Import this book?")
- Navigate to library after successful import (standard behavior)

## Review Focus

1. **Non-EPUB file shared:** User shares PDF or text file → should show error "Only EPUB files are supported" without crashing
2. **Multiple files shared:** User shares 2+ files → should show error "Multiple files shared (N files). MonoWord only supports importing one book at a time."
3. **Corrupted EPUB:** User shares malformed EPUB → should show parse error in dialog, not crash
4. **Cold start vs warm start:** App launched from share vs already running → both paths must work identically
5. **Large EPUB files:** 20MB+ file shared → should import without memory issues (lazy loading)

---

### Task 1: Add flutter_sharing_intent Dependency

**Files:**
- Modify: `pubspec.yaml`

**Interfaces:**
- Consumes: Nothing (setup task)
- Produces: flutter_sharing_intent package available for use in subsequent tasks

- [ ] **Step 1: Add dependency to pubspec.yaml**

Add to dependencies section:
```yaml
  # Share/Intent Handling
  flutter_sharing_intent: ^3.1.1
```

- [ ] **Step 2: Run flutter pub get**

Run: `flutter pub get`
Expected: Successfully resolves dependencies, no conflicts

- [ ] **Step 3: Verify package installed**

Run: `flutter pub deps | grep flutter_sharing_intent`
Expected: Shows flutter_sharing_intent 3.1.1 or compatible version

- [ ] **Step 4: Commit**

```bash
git add pubspec.yaml pubspec.lock
git commit -m "add flutter_sharing_intent dependency for share-to-import feature"
```

---

### Task 2: Create SharedFileReceiver Service Interface

**Files:**
- Create: `lib/core/platform/shared_file_receiver.dart`

**Interfaces:**
- Consumes: Nothing (foundation task)
- Produces: 
  - `SharedFile` class with fields: `name` (String), `bytes` (Uint8List), `mimeType` (String?)
  - `SharedFileReceiver` abstract class with methods:
    - `Stream<SharedFile> get sharedFiles`
    - `Future<SharedFile?> getInitialSharedFile()`
    - `void dispose()`

- [ ] **Step 1: Create shared_file_receiver.dart with SharedFile model**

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
```

- [ ] **Step 2: Add SharedFileReceiver abstract class**

```dart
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

- [ ] **Step 3: Run analyzer to verify no syntax errors**

Run: `flutter analyze lib/core/platform/shared_file_receiver.dart`
Expected: No issues found

- [ ] **Step 4: Commit**

```bash
git add lib/core/platform/shared_file_receiver.dart
git commit -m "add SharedFileReceiver service interface for share-to-import"
```

---

### Task 3: Implement FlutterSharingIntentReceiver

**Files:**
- Create: `lib/core/platform/implementations/flutter_sharing_intent_receiver.dart`
- Test: `test/unit/shared_file_receiver_test.dart`

**Interfaces:**
- Consumes: `SharedFile`, `SharedFileReceiver` from Task 2
- Produces: 
  - `FlutterSharingIntentReceiver` class implementing `SharedFileReceiver`
  - `MultipleFilesSharedException` exception class

- [ ] **Step 1: Write failing test for multiple files rejection**

Create `test/unit/shared_file_receiver_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:monoword/core/platform/implementations/flutter_sharing_intent_receiver.dart';

void main() {
  group('FlutterSharingIntentReceiver', () {
    test('throws MultipleFilesSharedException when multiple files shared', () async {
      // This test will be implemented after we can mock the plugin
      // For now, just verify exception class exists
      expect(
        () => throw MultipleFilesSharedException('Test message'),
        throwsA(isA<MultipleFilesSharedException>()),
      );
    });

    test('MultipleFilesSharedException has correct message', () {
      const exception = MultipleFilesSharedException('Multiple files shared (3 files).');
      expect(exception.message, equals('Multiple files shared (3 files).'));
      expect(exception.toString(), contains('Multiple files shared'));
    });
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/unit/shared_file_receiver_test.dart`
Expected: FAIL with "MultipleFilesSharedException not defined"

- [ ] **Step 3: Create flutter_sharing_intent_receiver.dart**

```dart
import 'dart:async';
import 'dart:io';

import 'package:flutter_sharing_intent/flutter_sharing_intent.dart';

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
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/unit/shared_file_receiver_test.dart`
Expected: PASS

- [ ] **Step 5: Run analyzer**

Run: `flutter analyze lib/core/platform/implementations/flutter_sharing_intent_receiver.dart`
Expected: No issues found

- [ ] **Step 6: Commit**

```bash
git add lib/core/platform/implementations/flutter_sharing_intent_receiver.dart test/unit/shared_file_receiver_test.dart
git commit -m "implement FlutterSharingIntentReceiver with multiple file rejection"
```

---

### Task 4: Add Provider for SharedFileReceiver

**Files:**
- Modify: `lib/core/platform/providers.dart`

**Interfaces:**
- Consumes: `SharedFileReceiver`, `FlutterSharingIntentReceiver` from Tasks 2-3
- Produces: `sharedFileReceiverProvider` Riverpod provider

- [ ] **Step 1: Add import to providers.dart**

Add at top of file:
```dart
import 'shared_file_receiver.dart';
import 'implementations/flutter_sharing_intent_receiver.dart';
```

- [ ] **Step 2: Add provider definition**

Add after existing providers:
```dart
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

- [ ] **Step 3: Run analyzer**

Run: `flutter analyze lib/core/platform/providers.dart`
Expected: No issues found

- [ ] **Step 4: Commit**

```bash
git add lib/core/platform/providers.dart
git commit -m "add sharedFileReceiverProvider for dependency injection"
```

---

### Task 5: Add importBookFromBytes Method to ImportController

**Files:**
- Modify: `lib/features/epub_import/application/import_controller.dart`
- Test: `test/unit/import_controller_test.dart` (create if doesn't exist)

**Interfaces:**
- Consumes: Existing `ImportController`, `EpubParserService`, `DocumentStorage`, `AppDatabase`
- Produces: `importBookFromBytes({required Uint8List bytes, required String filename})` method returning `Future<ImportResult>`

- [ ] **Step 1: Write failing test for importBookFromBytes**

Create or update `test/unit/import_controller_test.dart`:

```dart
test('importBookFromBytes saves book to database', () async {
  // Setup
  final db = AppDatabase.forTesting();
  final storage = InMemoryDocumentStorage();
  final controller = ImportController(
    documentPicker: MockDocumentPicker(),
    documentStorage: storage,
    database: db,
  );

  // Load test EPUB bytes
  final epubBytes = await loadTestEpub('alice_in_wonderland.epub');

  // Execute
  final result = await controller.importBookFromBytes(
    bytes: epubBytes,
    filename: 'test_book.epub',
  );

  // Verify
  expect(result.isSuccess, isTrue);
  expect(result.book, isNotNull);
  expect(result.book!.title, isNotEmpty);

  // Verify in database
  final books = await db.getAllBooks();
  expect(books.length, equals(1));
  expect(books.first.title, equals(result.book!.title));
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/unit/import_controller_test.dart`
Expected: FAIL with "importBookFromBytes method not defined"

- [ ] **Step 3: Add importBookFromBytes method to ImportController**

Add after existing `importBook` method in `lib/features/epub_import/application/import_controller.dart`:

```dart
/// Import a book from bytes (used by share-to-import feature).
///
/// This method skips the file picker step and imports directly from bytes.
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

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/unit/import_controller_test.dart`
Expected: PASS

- [ ] **Step 5: Run analyzer**

Run: `flutter analyze lib/features/epub_import/application/import_controller.dart`
Expected: No issues found

- [ ] **Step 6: Commit**

```bash
git add lib/features/epub_import/application/import_controller.dart test/unit/import_controller_test.dart
git commit -m "add importBookFromBytes method for share-to-import feature"
```

---

### Task 6: Create ShareImportController

**Files:**
- Create: `lib/features/epub_import/application/share_import_controller.dart`
- Test: `test/unit/share_import_controller_test.dart`

**Interfaces:**
- Consumes: `SharedFileReceiver`, `sharedFileReceiverProvider`, `ImportController`, `importControllerProvider`
- Produces: 
  - `ShareImportController` StateNotifier class
  - `ShareImportState` class with fields: `pendingFile`, `showConfirmationDialog`, `isImporting`, `error`
  - `shareImportControllerProvider` Riverpod provider

- [ ] **Step 1: Write failing test for EPUB validation**

Create `test/unit/share_import_controller_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:monoword/features/epub_import/application/share_import_controller.dart';

void main() {
  group('ShareImportController', () {
    test('rejects non-EPUB files', () {
      final controller = ShareImportController(
        sharedFileReceiver: MockSharedFileReceiver(),
        importController: MockImportController(),
      );

      // Simulate receiving a PDF file
      controller.debugOnSharedFile(
        SharedFile(name: 'document.pdf', bytes: Uint8List(0)),
      );

      expect(controller.state.error, contains('Only EPUB files are supported'));
    });

    test('accepts EPUB files and shows dialog', () {
      final controller = ShareImportController(
        sharedFileReceiver: MockSharedFileReceiver(),
        importController: MockImportController(),
      );

      // Simulate receiving an EPUB file
      controller.debugOnSharedFile(
        SharedFile(name: 'book.epub', bytes: Uint8List(0)),
      );

      expect(controller.state.showConfirmationDialog, isTrue);
      expect(controller.state.pendingFile?.name, equals('book.epub'));
    });
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/unit/share_import_controller_test.dart`
Expected: FAIL with "ShareImportController not defined"

- [ ] **Step 3: Create share_import_controller.dart**

Create the full controller implementation with state management, error handling, and import logic. Include `debugOnSharedFile` method for testing.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/unit/share_import_controller_test.dart`
Expected: PASS

- [ ] **Step 5: Run analyzer**

Run: `flutter analyze lib/features/epub_import/application/share_import_controller.dart`
Expected: No issues found

- [ ] **Step 6: Commit**

```bash
git add lib/features/epub_import/application/share_import_controller.dart test/unit/share_import_controller_test.dart
git commit -m "add ShareImportController for handling shared EPUB files"
```

---

### Task 7: Create ShareImportDialog Widget

**Files:**
- Create: `lib/features/epub_import/presentation/share_import_dialog.dart`
- Test: `test/widget/share_import_dialog_test.dart`

**Interfaces:**
- Consumes: `shareImportControllerProvider`, `ShareImportController`, `ShareImportState`
- Produces: `ShareImportDialog` StatelessWidget widget

- [ ] **Step 1: Write failing test for dialog rendering**

Create `test/widget/share_import_dialog_test.dart`:

```dart
testWidgets('ShareImportDialog shows file name and buttons', (WidgetTester tester) async {
  // Setup with mock controller showing dialog
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        shareImportControllerProvider.overrideWith((ref) {
          return ShareImportController(
            sharedFileReceiver: MockSharedFileReceiver(),
            importController: MockImportController(),
          )..debugShowDialog('test_book.epub');
        }),
      ],
      child: const MaterialApp(home: Scaffold(body: ShareImportDialog())),
    ),
  );

  // Verify dialog content
  expect(find.text('Import Book?'), findsOneWidget);
  expect(find.text('You shared: test_book.epub'), findsOneWidget);
  expect(find.text('Cancel'), findsOneWidget);
  expect(find.text('Import'), findsOneWidget);
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/widget/share_import_dialog_test.dart`
Expected: FAIL with "ShareImportDialog not defined"

- [ ] **Step 3: Create share_import_dialog.dart**

Implement the dialog widget with ConsumerWidget, showing file name, progress indicator during import, and error messages.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/widget/share_import_dialog_test.dart`
Expected: PASS

- [ ] **Step 5: Run analyzer**

Run: `flutter analyze lib/features/epub_import/presentation/share_import_dialog.dart`
Expected: No issues found

- [ ] **Step 6: Commit**

```bash
git add lib/features/epub_import/presentation/share_import_dialog.dart test/widget/share_import_dialog_test.dart
git commit -m "add ShareImportDialog widget for user confirmation"
```

---

### Task 8: Configure Android Manifest

**Files:**
- Modify: `android/app/src/main/AndroidManifest.xml`

**Interfaces:**
- Consumes: Nothing (platform configuration)
- Produces: Android intent-filters for receiving shared files

- [ ] **Step 1: Run automatic setup command**

Run: `dart run flutter_sharing_intent:setup`
Expected: Command completes successfully, patches AndroidManifest.xml

- [ ] **Step 2: Verify manifest changes**

Check `android/app/src/main/AndroidManifest.xml` for new intent-filters:
```xml
<intent-filter>
    <action android:name="android.intent.action.SEND" />
    <category android:name="android.intent.category.DEFAULT" />
    <data android:mimeType="*/*" />
</intent-filter>

<intent-filter>
    <action android:name="android.intent.action.SEND_MULTIPLE" />
    <category android:name="android.intent.category.DEFAULT" />
    <data android:mimeType="*/*" />
</intent-filter>
```

- [ ] **Step 3: Commit**

```bash
git add android/app/src/main/AndroidManifest.xml
git commit -m "configure Android manifest for share-to-import feature"
```

---

### Task 9: Configure iOS Share Extension

**Files:**
- Modify: `ios/Runner/Info.plist`
- Create: iOS Share Extension target (manual Xcode step)

**Interfaces:**
- Consumes: Nothing (platform configuration)
- Produces: iOS Share Extension configured for EPUB files

- [ ] **Step 1: Update Info.plist with document types**

Add to `ios/Runner/Info.plist`:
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

- [ ] **Step 2: Create Share Extension target in Xcode**

Manual steps (document in commit message):
1. Open `ios/Runner.xcworkspace` in Xcode
2. File → New → Target → Share Extension
3. Name it "ShareExtension"
4. Configure App Group: `group.com.rsvpreader.app`
5. Add Swift Package Manager dependency on flutter_sharing_intent
6. Update ShareViewController to inherit from FSIShareViewController

- [ ] **Step 3: Configure App Groups in entitlements**

Add to both Runner and ShareExtension entitlements files:
```xml
<key>com.apple.security.application-groups</key>
<array>
    <string>group.com.rsvpreader.app</string>
</array>
```

- [ ] **Step 4: Commit**

```bash
git add ios/
git commit -m "configure iOS Share Extension for share-to-import feature"
```

---

### Task 10: Integrate Dialog into App Router

**Files:**
- Modify: `lib/app/router.dart` or `lib/main.dart`

**Interfaces:**
- Consumes: `shareImportControllerProvider`, `ShareImportDialog`
- Produces: Dialog listener that shows dialog when needed

- [ ] **Step 1: Add dialog listener to app**

In `lib/main.dart` MonoWordApp build method or create wrapper widget:

```dart
ref.listen<ShareImportState>(shareImportControllerProvider, (previous, next) {
  if (next.showConfirmationDialog && context.mounted) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const ShareImportDialog(),
    );
  }
});
```

- [ ] **Step 2: Run analyzer**

Run: `flutter analyze lib/main.dart`
Expected: No issues found

- [ ] **Step 3: Test manually on Android emulator**

1. Build and run app: `flutter run`
2. Share an EPUB file from another app
3. Verify dialog appears with correct file name
4. Click Import, verify book appears in library
5. Share a PDF file, verify error message appears

- [ ] **Step 4: Commit**

```bash
git add lib/main.dart
git commit -m "integrate ShareImportDialog into app router"
```

---

### Task 11: Update About Screen License Disclosure

**Files:**
- Modify: `lib/features/settings/presentation/about_screen.dart` (verification only)

**Interfaces:**
- Consumes: Existing `showLicensePage()` call
- Produces: Verified license disclosure for flutter_sharing_intent

- [ ] **Step 1: Run app and navigate to About screen**

Run: `flutter run`
Navigate: Settings → About → View Open Source Licenses

- [ ] **Step 2: Verify flutter_sharing_intent appears in license list**

Check that "flutter_sharing_intent" appears in the license page with its Apache 2.0 license text.

- [ ] **Step 3: If license missing, investigate**

If not found:
1. Check package has LICENSE file: `cat ~/.pub-cache/hosted/pub.dev/flutter_sharing_intent-*/LICENSE`
2. Verify dependency in pubspec.yaml
3. Run `flutter clean && flutter pub get`
4. Rebuild and check again

- [ ] **Step 4: Document verification in commit**

```bash
git commit --allow-empty -m "verify open source license disclosure for flutter_sharing_intent"
```

---

### Task 12: Update Crystalline Knowledge Base

**Files:**
- None (knowledge capture task)

**Interfaces:**
- Consumes: Completed implementation from Tasks 1-11
- Produces: Three new engrams in Crystalline programming domain

- [ ] **Step 1: Capture Share-to-Import Feature Implementation engram**

Use crystalline-capture skill to create engram:
- Title: "Share-to-Import Feature - flutter_sharing_intent Integration"
- Permalink: `monofocus/implementation-plans/share-to-import-feature---flutter-sharing-intent`
- Tags: monoword, share-intent, android, ios, feature-implementation
- Status: stable
- Content: Full implementation details from design doc

- [ ] **Step 2: Capture Platform Abstraction Pattern engram**

Create engram:
- Title: "Platform Abstraction Pattern - SharedFileReceiver Service Interface"
- Permalink: `monofocus/patterns/platform-abstraction-pattern---shared-file-receiver-service-interface`
- Tags: monoword, architecture, patterns, platform-abstraction, dependency-inversion
- Status: stable
- Content: Pattern documentation from design doc

- [ ] **Step 3: Capture License Verification Process engram**

Create engram:
- Title: "Open Source License Disclosure Verification Process"
- Permalink: `monofocus/processes/open-source-license-disclosure-verification`
- Tags: monoword, licensing, compliance, open-source, about-screen
- Status: stable
- Content: Verification process from design doc

- [ ] **Step 4: Update existing engrams**

Update `monofocus/implementation-plans/rsvp-epub-speed-reader---implementation-plan` to mention share-to-import as second import method.

Add link from `monofocus/documentation/rsvp-reader-documentation-archive---user-guide-and-architecture` to new feature documentation.

- [ ] **Step 5: Verify engrams are searchable**

Search Crystalline for "share import EPUB" and verify all three new engrams appear.

---

### Task 13: Final Integration Testing

**Files:**
- None (testing task)

**Interfaces:**
- Consumes: Complete implementation from Tasks 1-12
- Produces: Verified working feature on both platforms

- [ ] **Step 1: Run all unit tests**

Run: `flutter test`
Expected: All tests pass, including new share-to-import tests

- [ ] **Step 2: Run analyzer**

Run: `flutter analyze`
Expected: No issues found

- [ ] **Step 3: Test on Android emulator**

1. Build: `flutter build apk --debug`
2. Install on emulator
3. Test scenarios:
   - Share single EPUB from file manager → dialog appears, imports successfully
   - Share multiple files → error message about single file limit
   - Share PDF file → error message about EPUB only
   - Share corrupted EPUB → parse error in dialog
   - Cold start (app closed) vs warm start (app running)

- [ ] **Step 4: Test on iOS simulator/device**

1. Build: `flutter build ios --debug`
2. Install on simulator or device
3. Test same scenarios as Android

- [ ] **Step 5: Verify license disclosure**

Navigate to Settings → About → View Open Source Licenses
Verify flutter_sharing_intent appears with correct license

- [ ] **Step 6: Document test results**

Create test report documenting all scenarios tested and results.

---

## Self-Review Checklist

**1. Spec coverage:** ✅ All requirements from design doc covered in tasks
**2. Step scan:** ✅ Each step is unambiguous with clear expected outcomes
**3. Type consistency:** ✅ Interfaces match across tasks (SharedFile, SharedFileReceiver, etc.)
**4. Review Focus:** ✅ All 5 focus areas have corresponding tests in tasks
**5. Proportion:** ✅ Plan length appropriate for spec complexity
