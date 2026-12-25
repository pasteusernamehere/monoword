# RSVP EPUB Speed Reader - Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a polished, offline-first RSVP speed reading application with EPUB support using Flutter and Dart, targeting Android first with iOS as a first-class follow-on platform.

**Architecture:** Feature-oriented modular architecture with clear separation between presentation, domain logic, data access, and platform integration. Core RSVP engine and EPUB processing remain platform-independent; platform-specific functionality isolated behind interfaces.

**Tech Stack:**
- Flutter 3.x (latest stable)
- Dart SDK (compatible with Flutter version)
- **State Management:** Riverpod 2.x - compile-time safety, excellent testing support, modern reactive patterns
- **Navigation:** GoRouter - officially maintained by Flutter team, simpler than AutoRoute for this app's needs
- **Database:** Drift (formerly Moor) - type-safe SQLite wrapper with reactive queries and migrations
- **EPUB Parsing:** epub_pro 5.6.0 - actively maintained fork with lazy loading, CFI support, and performance optimizations
- **File Picking:** file_picker 13.x - cross-platform native document picker (Android/iOS/desktop)

**Spec:** `/home/smorton/repos/MonoFocus/docs/specification.md` (project specification sections 1-17)

## Global Constraints

- Latest stable Flutter release with compatible Dart SDK
- Material 3 design system, customized appropriately
- All business logic independent of Flutter widgets and platform APIs
- No Android-specific dependencies in shared application code
- Offline-first: no network dependency for normal operation
- Privacy-focused: no analytics, tracking, telemetry, or account requirements
- Completely free: no ads, subscriptions, or in-app purchases
- Cross-platform by architectural design (Android + iOS primary targets)
- EPUB 2 and EPUB 3 support wherever practical
- Temporary project identifier: `rsvp_reader` (branding centralized for later renaming)

## Review Focus

1. **Large EPUB files (>50MB):** Memory usage during parsing must not crash or degrade; use lazy loading via epub_pro's openBook() API
2. **iOS app suspension/resume:** Reading position must persist correctly when iOS terminates backgrounded app; test with actual device lifecycle events
3. **ORP alignment jitter:** Word transitions must not cause horizontal layout shifts; anchor character must remain pixel-stable across word length changes
4. **Timing drift over extended sessions:** 1+ hour reading sessions must maintain accurate WPM without cumulative scheduling errors
5. **File picker permission handling:** Android SAF and iOS PHPicker have different permission models; imported files must be copied to app-managed storage immediately

---

## Phase 1: Foundation

**Objective:** Establish project structure, architecture boundaries, navigation, themes, and build configurations for both platforms.

### Task 1.1: Initialize Flutter Project and Repository Structure

**Files:**
- Create: `pubspec.yaml` (project configuration)
- Create: `analysis_options.yaml` (linting rules)
- Create: `lib/` directory structure per spec section 3
- Create: `test/` directory structure
- Create: `docs/architecture/` for ADRs
- Create: `test/fixtures/epubs/` (test EPUB files)

**Interfaces:**
- Produces: Project scaffolding ready for dependency installation
- Produces: Test EPUB fixtures for parser and reader testing

- [ ] **Step 1: Initialize Flutter project**

```bash
cd /home/smorton/repos/MonoFocus
flutter create --org com.rsvpreader --project-name rsvp_reader .
```

Expected: Creates `pubspec.yaml`, `lib/main.dart`, platform directories (`android/`, `ios/`)

- [ ] **Step 2: Create directory structure**

Create the feature-oriented structure from spec section 3:
```
lib/
  app/
    theme/
    configuration/
  core/
    models/
    services/
    storage/
    platform/
    utilities/
    widgets/
  features/
    library/
    reader/
    epub_import/
    bookmarks/
    reading_statistics/
    settings/

test/
  fixtures/
    epubs/
```

- [ ] **Step 3: Download test EPUB files from Project Gutenberg**

Download diverse test files for parser and performance testing:

```bash
mkdir -p test/fixtures/epubs

# Small file (~100KB) - Quick iteration testing
curl -L "https://www.gutenberg.org/ebooks/11.epub3.images" \
  -o test/fixtures/epubs/alice_in_wonderland.epub

# Medium file (~1MB) - Standard use case  
curl -L "https://www.gutenberg.org/ebooks/1342.epub3.images" \
  -o test/fixtures/epubs/pride_and_prejudice.epub

# Large file (~5-10MB) - Performance and memory testing
curl -L "https://www.gutenberg.org/ebooks/2701.epub3.images" \
  -o test/fixtures/epubs/moby_dick.epub
```

**Alternative sources if Gutenberg is unavailable:**
- Standard Ebooks: https://standardebooks.org/ (high-quality formatting)
- EPUB Test: https://epubtest.org/test-books/ (validation-focused)

Verify downloads:
```bash
ls -lh test/fixtures/epubs/
file test/fixtures/epubs/*.epub
```

Expected: Three `.epub` files with reasonable sizes (100KB, 1MB, 5-10MB)

- [ ] **Step 4: Add .gitignore for large test files**

Create or update `.gitignore` to exclude large EPUB files from version control:

```gitignore
# Test fixtures - large binary files
test/fixtures/epubs/*.epub
!test/fixtures/epubs/.gitkeep
```

Create placeholder:
```bash
touch test/fixtures/epubs/.gitkeep
```

- [ ] **Step 5: Configure analysis_options.yaml**

Enable strict linting for code quality. Start with Flutter's recommended lints and add project-specific rules for architectural boundaries.

- [ ] **Step 6: Verify project builds on Android**

```bash
flutter build apk --debug
```

Expected: Build succeeds, APK generated in `build/app/outputs/flutter-apk/`

- [ ] **Step 7: Commit initial structure**

```bash
git add .
git commit -m "Initialize Flutter project with feature-oriented structure and test fixtures"
```

---

### Task 1.2: Install and Configure Dependencies

**Files:**
- Modify: `pubspec.yaml` (add dependencies)

**Interfaces:**
- Consumes: Project structure from Task 1.1
- Produces: Dependency configuration for state management, navigation, database, EPUB parsing

- [ ] **Step 1: Add core dependencies to pubspec.yaml**

```yaml
dependencies:
  flutter:
    sdk: flutter
  
  # State Management
  flutter_riverpod: ^2.5.0
  
  # Navigation
  go_router: ^14.0.0
  
  # Database
  drift: ^2.18.0
  sqlite3_flutter_libs: ^0.5.0
  path_provider: ^2.1.0
  
  # EPUB Parsing
  epub_pro: ^5.6.0
  
  # File Picking
  file_picker: ^13.6.3
  
  # Utilities
  equatable: ^2.0.5
  freezed_annotation: ^2.4.1

dev_dependencies:
  flutter_test:
    sdk: flutter
  integration_test:
    sdk: flutter
  build_runner: ^2.4.0
  drift_dev: ^2.18.0
  freezed: ^2.4.1
  riverpod_generator: ^2.4.0
```

- [ ] **Step 2: Run pub get**

```bash
flutter pub get
```

Expected: All dependencies resolve without conflicts

- [ ] **Step 3: Configure code generation in build.yaml (if needed)**

Create `build.yaml` for Drift and Freezed if custom configuration is required.

- [ ] **Step 4: Verify dependencies compile**

```bash
flutter analyze
```

Expected: No errors (warnings acceptable at this stage)

- [ ] **Step 5: Commit dependencies**

```bash
git add pubspec.yaml pubspec.lock
git commit -m "Add core dependencies: Riverpod, GoRouter, Drift, epub_pro"
```

---

### Task 1.3: Implement Theme System (Light/Dark)

**Files:**
- Create: `lib/app/theme/app_theme.dart`
- Create: `lib/app/theme/color_schemes.dart`
- Create: `lib/app/theme/typography.dart`
- Test: `test/unit/theme_test.dart`

**Interfaces:**
- Produces: `AppTheme.light()`, `AppTheme.dark()` returning `ThemeData`
- Produces: Centralized color palette and typography scale

- [ ] **Step 1: Write failing test for theme structure**

```dart
// test/unit/theme_test.dart
void main() {
  group('AppTheme', () {
    test('light theme uses light color scheme', () {
      final theme = AppTheme.light();
      expect(theme.brightness, Brightness.light);
    });
    
    test('dark theme uses dark color scheme', () {
      final theme = AppTheme.dark();
      expect(theme.brightness, Brightness.dark);
    });
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

```bash
flutter test test/unit/theme_test.dart
```

Expected: FAIL with "AppTheme not defined"

- [ ] **Step 3: Implement AppTheme with Material 3 customization**

Create theme files with custom color schemes (avoid default Flutter blue), typography scale optimized for reading apps, and generous spacing. Use `ColorScheme.fromSeed()` with a custom seed color that reflects the app's identity.

- [ ] **Step 4: Run test to verify it passes**

```bash
flutter test test/unit/theme_test.dart
```

Expected: PASS

- [ ] **Step 5: Commit theme system**

```bash
git add lib/app/theme/ test/unit/theme_test.dart
git commit -m "Implement light and dark theme system with Material 3"
```

---

### Task 1.4: Implement Navigation Shell with GoRouter

**Files:**
- Create: `lib/app/router.dart`
- Create: `lib/features/library/presentation/library_screen.dart` (placeholder)
- Create: `lib/features/settings/presentation/settings_screen.dart` (placeholder)
- Modify: `lib/main.dart`

**Interfaces:**
- Produces: `appRouter` provider returning configured `GoRouter` instance
- Produces: Route constants for Library, Reader, Settings

- [ ] **Step 1: Write failing test for router configuration**

```dart
// test/unit/router_test.dart
void main() {
  group('App Router', () {
    test('initial route is library', () {
      final router = createTestRouter();
      expect(router.routerDelegate.currentConfiguration.matches.first.matchedLocation, '/');
    });
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

```bash
flutter test test/unit/router_test.dart
```

Expected: FAIL with "createTestRouter not defined"

- [ ] **Step 3: Implement GoRouter configuration**

Create router with routes for `/` (library), `/reader/:bookId`, `/settings`. Use `StatefulShellRoute` for bottom navigation if appropriate, or simple page routes. Define route name constants.

- [ ] **Step 4: Create placeholder screens**

Minimal scaffold widgets for Library and Settings so navigation works.

- [ ] **Step 5: Wire router into main.dart**

Replace default `MaterialApp` with `ConsumerWidget` using `MaterialApp.router`.

- [ ] **Step 6: Run test to verify it passes**

```bash
flutter test test/unit/router_test.dart
```

Expected: PASS

- [ ] **Step 7: Manual checkpoint - Verify navigation works**

```bash
flutter run
```

**Checkpoint:** App launches, shows library placeholder, can navigate to settings via button. No crashes.

- [ ] **Step 8: Commit navigation**

```bash
git add lib/app/router.dart lib/features/ lib/main.dart test/unit/router_test.dart
git commit -m "Implement GoRouter navigation shell with placeholder screens"
```

---

### Task 1.5: Set Up Drift Database Infrastructure

**Files:**
- Create: `lib/core/storage/database.dart`
- Create: `lib/core/storage/tables/books_table.dart`
- Create: `lib/core/storage/tables/reading_progress_table.dart`
- Test: `test/unit/database_test.dart`

**Interfaces:**
- Produces: `AppDatabase` class extending `_$AppDatabase`
- Produces: Table definitions for books, reading_progress, bookmarks, settings, statistics

- [ ] **Step 1: Write failing test for database initialization**

```dart
// test/unit/database_test.dart
void main() {
  group('AppDatabase', () {
    test('can create in-memory database', () async {
      final db = AppDatabase.forTesting();
      expect(db, isNotNull);
      await db.close();
    });
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

```bash
flutter test test/unit/database_test.dart
```

Expected: FAIL with "AppDatabase not defined"

- [ ] **Step 3: Define Drift table schemas**

Create tables for:
- `books`: id, title, author, filePath, coverImagePath, importedAt, lastOpenedAt
- `reading_progress`: bookId, chapterIndex, wordIndex, cfi, updatedAt
- `bookmarks`: id, bookId, chapterIndex, wordIndex, description, createdAt
- `settings`: key, value (JSON-encoded)
- `reading_statistics`: id, bookId, sessionId, startTime, endTime, wordsPresented, avgWpm

- [ ] **Step 4: Implement AppDatabase class**

Extend `_$AppDatabase`, add table getters, configure migrations. Add `forTesting()` constructor using `NativeDatabase.memory()`.

- [ ] **Step 5: Run code generation**

```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

Expected: Generates `database.g.dart` with table classes and DAO methods

- [ ] **Step 6: Run test to verify it passes**

```bash
flutter test test/unit/database_test.dart
```

Expected: PASS

- [ ] **Step 7: Commit database infrastructure**

```bash
git add lib/core/storage/ test/unit/database_test.dart
git commit -m "Set up Drift database with schema for books, progress, bookmarks"
```

---

### Task 1.6: Create Platform Abstraction Interfaces

**Files:**
- Create: `lib/core/platform/document_picker.dart`
- Create: `lib/core/platform/document_storage.dart`
- Create: `lib/core/platform/application_lifecycle.dart`
- Create: `lib/core/platform/screen_awake_service.dart`

**Interfaces:**
- Produces: Abstract interfaces for platform-dependent services
- Produces: Riverpod providers for dependency injection

- [ ] **Step 1: Define DocumentPicker interface**

```dart
abstract class DocumentPicker {
  Future<PickedFile?> pickEpub();
  Future<List<PickedFile>> pickMultipleEpubs();
}

class PickedFile {
  final String name;
  final Uint8List bytes;
  // No file path - abstracted away for iOS compatibility
}
```

- [ ] **Step 2: Define DocumentStorage interface**

```dart
abstract class DocumentStorage {
  Future<String> saveDocument(Uint8List bytes, String filename);
  Future<Uint8List?> loadDocument(String storageKey);
  Future<void> deleteDocument(String storageKey);
}
```

- [ ] **Step 3: Define ApplicationLifecycle interface**

```dart
abstract class ApplicationLifecycle {
  Stream<AppLifecycleState> get stateChanges;
  AppLifecycleState get currentState;
}

enum AppLifecycleState { resumed, inactive, paused, detached }
```

- [ ] **Step 4: Define ScreenAwakeService interface**

```dart
abstract class ScreenAwakeService {
  Future<void> enable();
  Future<void> disable();
}
```

- [ ] **Step 5: Create Riverpod providers with default implementations**

Provide mock/no-op implementations for development. Real implementations will be injected per-platform later.

- [ ] **Step 6: Commit platform interfaces**

```bash
git add lib/core/platform/
git commit -m "Define platform abstraction interfaces for document handling and lifecycle"
```

---

### Task 1.7: Verify iOS Build Configuration

**Files:**
- Modify: `ios/Runner/Info.plist` (if needed)
- Create: `docs/architecture/ios-compatibility-checklist.md`

**Interfaces:**
- Consumes: All previous tasks
- Produces: Verified iOS build configuration

- [ ] **Step 1: Attempt iOS build**

```bash
cd ios
pod install
cd ..
flutter build ios --debug --no-codesign
```

Expected: Build succeeds or reveals missing configuration

- [ ] **Step 2: Document any iOS-specific requirements discovered**

Create checklist covering:
- Minimum iOS version (14.0+ for file_picker)
- Required permissions in Info.plist
- Safe area handling considerations
- Sandbox storage paths

- [ ] **Step 3: Fix any iOS build issues**

Update `Info.plist`, Podfile, or deployment target as needed.

- [ ] **Step 4: Manual checkpoint - Verify both platforms compile**

```bash
flutter build apk --debug
flutter build ios --debug --no-codesign
```

**Checkpoint:** Both Android and iOS debug builds succeed without errors. This confirms architectural decisions haven't introduced platform-specific blockers.

- [ ] **Step 5: Commit iOS configuration**

```bash
git add ios/ docs/architecture/ios-compatibility-checklist.md
git commit -m "Configure iOS build settings and document compatibility requirements"
```

---

## Phase 2: RSVP Engine (Highest Priority)

**Objective:** Build the core speed reading engine with tokenization, ORP calculation, timing, and playback controls. Validate the reading experience before EPUB integration.

### Task 2.1: Implement Word Tokenizer

**Files:**
- Create: `lib/core/services/word_tokenizer.dart`
- Test: `test/unit/word_tokenizer_test.dart`

**Interfaces:**
- Produces: `WordTokenizer.tokenize(String text) -> List<TokenizedWord>`
- Produces: `TokenizedWord` class with text, punctuation info, position

- [ ] **Step 1: Write failing tests for tokenizer**

```dart
// test/unit/word_tokenizer_test.dart
void main() {
  group('WordTokenizer', () {
    test('splits simple sentence into words', () {
      final result = WordTokenizer.tokenize('Hello world');
      expect(result.length, 2);
      expect(result[0].text, 'Hello');
      expect(result[1].text, 'world');
    });
    
    test('preserves punctuation attached to words', () {
      final result = WordTokenizer.tokenize('Hello, world!');
      expect(result[0].text, 'Hello,');
      expect(result[0].hasComma, true);
      expect(result[1].text, 'world!');
      expect(result[1].hasExclamation, true);
    });
    
    test('handles multiple spaces and newlines', () {
      final result = WordTokenizer.tokenize('Hello   world\n\nHow  are  you?');
      expect(result.length, 5);
    });
    
    test('marks paragraph boundaries', () {
      final result = WordTokenizer.tokenize('First para.\n\nSecond para.');
      expect(result[2].isParagraphStart, true);
    });
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

```bash
flutter test test/unit/word_tokenizer_test.dart
```

Expected: FAIL with "WordTokenizer not defined"

- [ ] **Step 3: Implement WordTokenizer**

Use regex or manual parsing to split text into words while preserving punctuation. Each `TokenizedWord` should track:
- The word text (including attached punctuation)
- Boolean flags: `hasComma`, `hasPeriod`, `hasQuestionMark`, `hasExclamation`, `hasSemicolon`, `hasColon`
- `isParagraphStart`: true if preceded by double newline
- `wordIndex`: position in the sequence

Handle Unicode correctly (non-English text).

- [ ] **Step 4: Run tests to verify they pass**

```bash
flutter test test/unit/word_tokenizer_test.dart
```

Expected: All PASS

- [ ] **Step 5: Commit tokenizer**

```bash
git add lib/core/services/word_tokenizer.dart test/unit/word_tokenizer_test.dart
git commit -m "Implement word tokenizer with punctuation detection"
```

---

### Task 2.2: Implement ORP (Optimal Recognition Point) Calculator

**Files:**
- Create: `lib/core/services/orp_calculator.dart`
- Test: `test/unit/orp_calculator_test.dart`

**Interfaces:**
- Produces: `OrpCalculator.calculate(String word) -> int` returning character index
- Produces: Configurable ORP strategy (allow different algorithms)

- [ ] **Step 1: Write failing tests for ORP calculation**

```dart
// test/unit/orp_calculator_test.dart
void main() {
  group('OrpCalculator', () {
    test('short words (1-3 chars) use center character', () {
      expect(OrpCalculator.calculate('I'), 0);
      expect(OrpCalculator.calculate('is'), 1); // or 0, depending on strategy
      expect(OrpCalculator.calculate('the'), 1);
    });
    
    test('medium words (4-7 chars) use slightly left of center', () {
      expect(OrpCalculator.calculate('word'), 2);
      expect(OrpCalculator.calculate('reader'), 3);
      expect(OrpCalculator.calculate('speed'), 2);
    });
    
    test('long words (8+ chars) use approximately 40% from left', () {
      expect(OrpCalculator.calculate('recognition'), 4);
      expect(OrpCalculator.calculate('application'), 4);
      expect(OrpCalculator.calculate('extraordinarily'), 6);
    });
    
    test('handles punctuation without affecting ORP', () {
      // ORP should be based on word length, not including trailing punctuation
      final withPeriod = OrpCalculator.calculate('word.');
      final withoutPeriod = OrpCalculator.calculate('word');
      expect(withPeriod, withoutPeriod);
    });
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

```bash
flutter test test/unit/orp_calculator_test.dart
```

Expected: FAIL with "OrpCalculator not defined"

- [ ] **Step 3: Implement ORP calculation algorithm**

Use a lookup table or formula based on word length. Common approach:
- 1-3 chars: center (length // 2)
- 4-5 chars: length * 0.4 rounded
- 6-7 chars: length * 0.4 rounded  
- 8-9 chars: length * 0.38 rounded
- 10+ chars: length * 0.37 rounded

Strip trailing punctuation before calculating, then apply to original word. Make the strategy injectable for future customization.

- [ ] **Step 4: Run tests to verify they pass**

```bash
flutter test test/unit/orp_calculator_test.dart
```

Expected: All PASS

- [ ] **Step 5: Commit ORP calculator**

```bash
git add lib/core/services/orp_calculator.dart test/unit/orp_calculator_test.dart
git commit -m "Implement ORP calculator with configurable strategy"
```

---

### Task 2.3: Implement Timing Engine with Drift-Free Scheduling

**Files:**
- Create: `lib/core/services/timing_engine.dart`
- Test: `test/unit/timing_engine_test.dart`

**Interfaces:**
- Produces: `TimingEngine` class with start, pause, resume, stop methods
- Produces: Stream of word presentation events with accurate timing

- [ ] **Step 1: Write failing tests for timing accuracy**

```dart
// test/unit/timing_engine_test.dart
void main() {
  group('TimingEngine', () {
    test('presents words at specified WPM', () async {
      final engine = TimingEngine(wpm: 300); // 200ms per word
      final events = <TimingEvent>[];
      
      engine.eventStream.listen(events.add);
      engine.start(words: ['word1', 'word2', 'word3']);
      
      await Future.delayed(Duration(milliseconds: 650));
      engine.stop();
      
      // Should have presented ~3 words in 600ms at 300 WPM
      expect(events.length, greaterThanOrEqualTo(2));
      expect(events.length, lessThanOrEqualTo(4));
    });
    
    test('pause and resume maintains position', () async {
      final engine = TimingEngine(wpm: 300);
      engine.start(words: ['a', 'b', 'c', 'd']);
      
      await Future.delayed(Duration(milliseconds: 250));
      engine.pause();
      
      final pausedIndex = engine.currentIndex;
      
      await Future.delayed(Duration(milliseconds: 500));
      expect(engine.currentIndex, pausedIndex); // No advancement while paused
      
      engine.resume();
      await Future.delayed(Duration(milliseconds: 250));
      expect(engine.currentIndex, greaterThan(pausedIndex));
    });
    
    test('WPM changes take effect at next word boundary', () async {
      final engine = TimingEngine(wpm: 300);
      engine.start(words: List.generate(10, (i) => 'word$i'));
      
      await Future.delayed(Duration(milliseconds: 200));
      engine.setWpm(600); // Double speed
      
      // Next word should use new timing
      final nextEvent = await engine.eventStream.first;
      expect(nextEvent.expectedDurationMs, lessThan(150));
    });
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

```bash
flutter test test/unit/timing_engine_test.dart
```

Expected: FAIL with "TimingEngine not defined"

- [ ] **Step 3: Implement TimingEngine using Ticker or Stopwatch-based scheduling**

**Critical:** Do NOT use chained `Future.delayed` calls (accumulates drift). Instead:
- Use `Ticker` from Flutter's scheduler binding, OR
- Use a single `Timer.periodic` with absolute time calculations
- Track `startTime` and calculate expected presentation time for each word index
- Apply punctuation pause multipliers to duration calculations

The engine should:
- Accept a list of `TokenizedWord` objects
- Calculate base duration from WPM: `(60 * 1000) / wpm` milliseconds per word
- Apply multipliers: comma (1.5x), period (2x), paragraph break (3x), etc.
- Emit events with: word text, ORP index, expected duration, actual timestamp

- [ ] **Step 4: Run tests to verify they pass**

```bash
flutter test test/unit/timing_engine_test.dart
```

Expected: All PASS (timing tests may need tolerance adjustments)

- [ ] **Step 5: Commit timing engine**

```bash
git add lib/core/services/timing_engine.dart test/unit/timing_engine_test.dart
git commit -m "Implement drift-free timing engine with WPM adjustment"
```

---

### Task 2.4: Implement RSVP Reader UI with ORP Display

**Files:**
- Create: `lib/features/reader/presentation/rsvp_reader_screen.dart`
- Create: `lib/features/reader/presentation/orp_word_display.dart`
- Create: `lib/features/reader/presentation/playback_controls.dart`
- Test: `test/widget/rsvp_reader_test.dart`

**Interfaces:**
- Consumes: WordTokenizer, OrpCalculator, TimingEngine from previous tasks
- Produces: Reader screen widget displaying one word at a time with ORP alignment

- [ ] **Step 1: Write failing widget test for reader display**

```dart
// test/widget/rsvp_reader_test.dart
void main() {
  testWidgets('displays single word with ORP alignment', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: RsvpReaderScreen(sampleWords: ['Hello', 'world']),
      ),
    );
    
    // Should display one word centered
    expect(find.text('Hello'), findsOneWidget);
    expect(find.text('world'), findsNothing);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

```bash
flutter test test/widget/rsvp_reader_test.dart
```

Expected: FAIL with "RsvpReaderScreen not defined"

- [ ] **Step 3: Implement ORP word display widget**

Create a widget that:
- Takes current word and ORP index as input
- Uses `Stack` or `CustomMultiChildLayout` to position the ORP character at a fixed screen location
- Large, legible typography (start with 48sp, make configurable)
- Optional ORP highlighting (colored underline or background on anchor char)
- Smooth transitions between words (fade or slide, respect reduced-motion preference)

- [ ] **Step 4: Implement basic playback controls**

Play/pause button, WPM slider (100-1000), progress indicator. Controls should fade during playback and reappear on tap.

- [ ] **Step 5: Wire TimingEngine to UI**

Use Riverpod to manage reader state. Subscribe to timing engine events, update displayed word accordingly.

- [ ] **Step 6: Run test to verify it passes**

```bash
flutter test test/widget/rsvp_reader_test.dart
```

Expected: PASS

- [ ] **Step 7: Manual checkpoint - Test reading experience with sample text**

```bash
flutter run
```

**Checkpoint:** 
- Navigate to reader (temporary route or button)
- Sample text displays one word at a time
- ORP character stays in consistent position as words change length
- Play/pause works
- WPM slider adjusts speed
- No horizontal jitter when switching between short and long words

- [ ] **Step 8: Commit reader UI**

```bash
git add lib/features/reader/ test/widget/rsvp_reader_test.dart
git commit -m "Implement RSVP reader UI with ORP display and playback controls"
```

---

### Task 2.5: Implement Punctuation Pause Multipliers

**Files:**
- Modify: `lib/core/services/timing_engine.dart`
- Create: `lib/core/models/pause_config.dart`
- Test: `test/unit/pause_multipliers_test.dart`

**Interfaces:**
- Consumes: TimingEngine from Task 2.3
- Produces: Configurable pause multipliers for different punctuation types

- [ ] **Step 1: Write failing tests for pause multipliers**

```dart
// test/unit/pause_multipliers_test.dart
void main() {
  group('Pause Multipliers', () {
    test('comma adds 50% extra duration', () {
      final config = PauseConfig.defaultConfig();
      final baseDuration = 200; // ms at 300 WPM
      
      final wordWithComma = TokenizedWord(text: 'word,', hasComma: true);
      final adjusted = config.applyMultiplier(baseDuration, wordWithComma);
      
      expect(adjusted, 300); // 200 * 1.5
    });
    
    test('period adds 100% extra duration', () {
      final config = PauseConfig.defaultConfig();
      final wordWithPeriod = TokenizedWord(text: 'end.', hasPeriod: true);
      final adjusted = config.applyMultiplier(200, wordWithPeriod);
      
      expect(adjusted, 400); // 200 * 2.0
    });
    
    test('paragraph break adds 200% extra duration', () {
      final config = PauseConfig.defaultConfig();
      final paraStart = TokenizedWord(text: 'New', isParagraphStart: true);
      final adjusted = config.applyMultiplier(200, paraStart);
      
      expect(adjusted, 600); // 200 * 3.0
    });
    
    test('multipliers are configurable', () {
      final custom = PauseConfig(
        commaMultiplier: 1.2,
        periodMultiplier: 1.5,
        paragraphMultiplier: 2.0,
      );
      
      final word = TokenizedWord(text: 'test,', hasComma: true);
      expect(custom.applyMultiplier(200, word), 240);
    });
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

```bash
flutter test test/unit/pause_multipliers_test.dart
```

Expected: FAIL with "PauseConfig not defined"

- [ ] **Step 3: Implement PauseConfig and integrate into TimingEngine**

Create configuration class with default multipliers. Modify TimingEngine to apply multipliers when calculating word duration based on `TokenizedWord` punctuation flags.

- [ ] **Step 4: Run tests to verify they pass**

```bash
flutter test test/unit/pause_multipliers_test.dart
flutter test test/unit/timing_engine_test.dart # Ensure existing tests still pass
```

Expected: All PASS

- [ ] **Step 5: Commit pause multipliers**

```bash
git add lib/core/models/pause_config.dart lib/core/services/timing_engine.dart test/unit/pause_multipliers_test.dart
git commit -m "Add configurable punctuation pause multipliers to timing engine"
```

---

### Task 2.6: Implement Playback Controls (Previous/Next Word, Chapter Navigation)

**Files:**
- Modify: `lib/features/reader/presentation/playback_controls.dart`
- Create: `lib/features/reader/application/reader_controller.dart`
- Test: `test/widget/playback_controls_test.dart`

**Interfaces:**
- Consumes: TimingEngine, reader state
- Produces: Controls for previous word, next word, skip forward/backward, restart chapter

- [ ] **Step 1: Write failing tests for navigation controls**

```dart
// test/widget/playback_controls_test.dart
testWidgets('next word button advances position', (tester) async {
  // Setup reader with multiple words
  await tester.pumpWidget(createTestReader());
  
  final initialIndex = readerController.currentIndex;
  await tester.tap(find.byIcon(Icons.skip_next));
  await tester.pump();
  
  expect(readerController.currentIndex, initialIndex + 1);
});

testWidgets('previous word button goes back', (tester) async {
  // Setup and advance first
  await tester.pumpWidget(createTestReader());
  await tester.tap(find.byIcon(Icons.skip_next));
  await tester.pump();
  
  final currentIndex = readerController.currentIndex;
  await tester.tap(find.byIcon(Icons.skip_previous));
  await tester.pump();
  
  expect(readerController.currentIndex, currentIndex - 1);
});
```

- [ ] **Step 2: Run tests to verify they fail**

Expected: FAIL with missing control implementations

- [ ] **Step 3: Implement ReaderController with navigation methods**

Create Riverpod controller managing:
- Current word index
- Play/pause state
- Methods: `nextWord()`, `previousWord()`, `skipForward(seconds)`, `skipBackward(seconds)`, `restartChapter()`

Wire controls to call these methods.

- [ ] **Step 4: Run tests to verify they pass**

```bash
flutter test test/widget/playback_controls_test.dart
```

Expected: All PASS

- [ ] **Step 5: Manual checkpoint - Test full playback flow**

```bash
flutter run
```

**Checkpoint:**
- Can play through sample text
- Previous/next word buttons work
- Skip forward/backward works (e.g., ±10 words)
- Restart chapter returns to beginning
- WPM changes during playback take effect smoothly
- Pause/resume preserves position correctly

- [ ] **Step 6: Commit playback controls**

```bash
git add lib/features/reader/ test/widget/playback_controls_test.dart
git commit -m "Implement playback navigation controls with reader controller"
```

---

### Task 2.7: Implement Progress Tracking and Persistence

**Files:**
- Create: `lib/features/reader/application/progress_repository.dart`
- Modify: `lib/core/storage/database.dart` (add progress queries)
- Test: `test/unit/progress_tracking_test.dart`

**Interfaces:**
- Consumes: Drift database from Task 1.5, TimingEngine position
- Produces: Repository for saving/loading reading progress

- [ ] **Step 1: Write failing tests for progress persistence**

```dart
// test/unit/progress_tracking_test.dart
void main() {
  group('ProgressRepository', () {
    test('saves and loads reading position', () async {
      final repo = ProgressRepository(testDatabase);
      
      await repo.saveProgress(
        bookId: 'book123',
        chapterIndex: 2,
        wordIndex: 450,
        cfi: 'epubcfi(/6/4!/4/2)',
      );
      
      final loaded = await repo.loadProgress('book123');
      expect(loaded!.chapterIndex, 2);
      expect(loaded.wordIndex, 450);
    });
    
    test('updates existing progress on subsequent saves', () async {
      final repo = ProgressRepository(testDatabase);
      
      await repo.saveProgress(bookId: 'book1', chapterIndex: 0, wordIndex: 10);
      await repo.saveProgress(bookId: 'book1', chapterIndex: 1, wordIndex: 5);
      
      final loaded = await repo.loadProgress('book1');
      expect(loaded!.chapterIndex, 1);
      expect(loaded.wordIndex, 5);
    });
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Expected: FAIL with "ProgressRepository not defined"

- [ ] **Step 3: Implement ProgressRepository**

Use Drift DAO methods to insert/update reading_progress table. Handle upsert logic (update if exists, insert if new).

- [ ] **Step 4: Integrate with reader - save progress periodically**

Add auto-save every N words or on pause/backgrounding. Use Riverpod lifecycle hooks.

- [ ] **Step 5: Run tests to verify they pass**

```bash
flutter test test/unit/progress_tracking_test.dart
```

Expected: All PASS

- [ ] **Step 6: Manual checkpoint - Test progress restoration**

```bash
flutter run
```

**Checkpoint:**
- Read partway through sample text
- Close app completely
- Reopen app
- Reading position is restored to where you left off
- Progress indicator shows correct position

- [ ] **Step 7: Commit progress tracking**

```bash
git add lib/features/reader/application/progress_repository.dart lib/core/storage/ test/unit/progress_tracking_test.dart
git commit -m "Implement reading progress persistence with auto-save"
```

---

## Phase 3: EPUB Library

**Objective:** Implement EPUB importing, parsing, metadata extraction, and library management. Connect the RSVP engine to real book content.

### Task 3.1: Implement Document Picker Integration

**Files:**
- Create: `lib/core/platform/implementations/native_document_picker.dart`
- Modify: `lib/core/platform/document_picker.dart` (add platform-specific provider)
- Test: `test/integration/document_picker_test.dart`

**Interfaces:**
- Consumes: file_picker package, DocumentPicker interface from Task 1.6
- Produces: Working document picker for Android and iOS

- [ ] **Step 1: Implement NativeDocumentPicker using file_picker**

```dart
class NativeDocumentPicker implements DocumentPicker {
  @override
  Future<PickedFile?> pickEpub() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['epub'],
      withData: true, // Important for iOS compatibility
    );
    
    if (result == null || result.files.isEmpty) return null;
    
    final file = result.files.first;
    return PickedFile(
      name: file.name,
      bytes: file.bytes!, // Use bytes, not path (iOS doesn't expose paths)
    );
  }
}
```

- [ ] **Step 2: Create platform-specific provider**

Use Riverpod to inject the correct implementation based on platform. For now, use native implementation on both platforms.

- [ ] **Step 3: Write integration test (manual for now)**

Document picker requires user interaction, so create a test screen that exercises it.

- [ ] **Step 4: Manual checkpoint - Test file picking on Android**

```bash
flutter run
```

**Checkpoint:**
- Tap "Import Book" button
- Native file picker opens
- Can select .epub file from device storage
- File bytes are loaded into memory successfully
- No crash or permission errors

- [ ] **Step 5: Commit document picker**

```bash
git add lib/core/platform/ test/integration/document_picker_test.dart
git commit -m "Implement native document picker for EPUB files"
```

---

### Task 3.2: Implement Document Storage Service

**Files:**
- Create: `lib/core/storage/implementations/local_document_storage.dart`
- Modify: `lib/core/platform/document_storage.dart` (add provider)
- Test: `test/unit/document_storage_test.dart`

**Interfaces:**
- Consumes: path_provider, DocumentStorage interface from Task 1.6
- Produces: Service for copying imported files to app-managed storage

- [ ] **Step 1: Write failing tests for document storage**

```dart
// test/unit/document_storage_test.dart
void main() {
  group('LocalDocumentStorage', () {
    test('saves document and returns storage key', () async {
      final storage = LocalDocumentStorage(testTempDir);
      
      final bytes = Uint8List.fromList([1, 2, 3, 4]);
      final key = await storage.saveDocument(bytes, 'test.epub');
      
      expect(key, isNotEmpty);
      expect(await storage.loadDocument(key), equals(bytes));
    });
    
    test('deletes document from storage', () async {
      final storage = LocalDocumentStorage(testTempDir);
      
      final key = await storage.saveDocument(Uint8List.fromList([1]), 'test.epub');
      await storage.deleteDocument(key);
      
      expect(await storage.loadDocument(key), isNull);
    });
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Expected: FAIL with "LocalDocumentStorage not defined"

- [ ] **Step 3: Implement LocalDocumentStorage**

Use `path_provider` to get app documents directory. Save files with unique keys (UUID or hash). Handle iOS sandbox restrictions correctly.

- [ ] **Step 4: Run tests to verify they pass**

```bash
flutter test test/unit/document_storage_test.dart
```

Expected: All PASS

- [ ] **Step 5: Commit document storage**

```bash
git add lib/core/storage/ test/unit/document_storage_test.dart
git commit -m "Implement local document storage with app-managed paths"
```

---

### Task 3.3: Implement EPUB Parser Service

**Files:**
- Create: `lib/features/epub_import/application/epub_parser_service.dart`
- Create: `lib/core/models/epub_book.dart`
- Test: `test/unit/epub_parser_test.dart`

**Interfaces:**
- Consumes: epub_pro package, DocumentStorage from Task 3.2
- Produces: Parsed EPUB metadata, chapters, cover image

- [ ] **Step 1: Create test EPUB fixture**

Add a small test EPUB file to `test/fixtures/` for parsing tests.

- [ ] **Step 2: Write failing tests for EPUB parsing**

```dart
// test/unit/epub_parser_test.dart
void main() {
  group('EpubParserService', () {
    test('extracts title and author from EPUB', () async {
      final parser = EpubParserService();
      final bytes = await loadTestEpub();
      
      final book = await parser.parse(bytes);
      
      expect(book.title, isNotEmpty);
      expect(book.author, isNotEmpty);
    });
    
    test('extracts chapters in correct order', () async {
      final parser = EpubParserService();
      final bytes = await loadTestEpub();
      
      final book = await parser.parse(bytes);
      
      expect(book.chapters.length, greaterThan(0));
      expect(book.chapters[0].title, isNotNull);
    });
    
    test('extracts cover image if present', () async {
      final parser = EpubParserService();
      final bytes = await loadTestEpub();
      
      final book = await parser.parse(bytes);
      
      // Cover may or may not exist depending on test EPUB
      if (book.coverImageBytes != null) {
        expect(book.coverImageBytes!.length, greaterThan(0));
      }
    });
  });
}
```

- [ ] **Step 3: Run tests to verify they fail**

Expected: FAIL with "EpubParserService not defined"

- [ ] **Step 4: Implement EpubParserService using epub_pro**

Use `EpubReader.openBook()` for lazy loading (better memory performance). Extract:
- Title, author(s), publisher
- Cover image bytes
- Chapter list with titles and HTML content
- Table of contents structure

Convert to domain models (`EpubBook`, `EpubChapter`).

- [ ] **Step 5: Run tests to verify they pass**

```bash
flutter test test/unit/epub_parser_test.dart
```

Expected: All PASS

- [ ] **Step 6: Commit EPUB parser**

```bash
git add lib/features/epub_import/ lib/core/models/epub_book.dart test/unit/epub_parser_test.dart test/fixtures/
git commit -m "Implement EPUB parser service with metadata and chapter extraction"
```

---

### Task 3.4: Implement Book Import Workflow

**Files:**
- Create: `lib/features/epub_import/application/import_controller.dart`
- Create: `lib/features/epub_import/presentation/import_screen.dart`
- Modify: `lib/core/storage/database.dart` (add book insertion)
- Test: `test/integration/book_import_test.dart`

**Interfaces:**
- Consumes: DocumentPicker, DocumentStorage, EpubParserService, Database
- Produces: Complete import flow from file selection to library entry

- [ ] **Step 1: Write failing test for import workflow**

```dart
// test/integration/book_import_test.dart
test('complete import workflow adds book to database', () async {
  // Mock document picker to return test EPUB
  // Run import controller
  // Verify book exists in database with correct metadata
});
```

- [ ] **Step 2: Implement ImportController**

Orchestrate the flow:
1. Pick file via DocumentPicker
2. Save to DocumentStorage
3. Parse EPUB via EpubParserService
4. Insert book record into database
5. Save cover image to storage
6. Return success/failure

- [ ] **Step 3: Create import UI screen**

Simple screen with "Import Book" button, progress indicator, success/error states.

- [ ] **Step 4: Run tests to verify they pass**

Expected: All PASS

- [ ] **Step 5: Manual checkpoint - Test complete import on Android**

```bash
flutter run
```

**Checkpoint:**
- Tap "Import Book"
- Select EPUB from device
- Progress indicator shows during parsing
- Success message appears
- Book appears in library (even if library UI is minimal)
- Can reopen app and book is still there

- [ ] **Step 6: Commit import workflow**

```bash
git add lib/features/epub_import/ test/integration/book_import_test.dart
git commit -m "Implement complete EPUB import workflow with database persistence"
```

---

### Task 3.5: Implement Library Screen with Book Grid

**Files:**
- Create: `lib/features/library/presentation/library_screen.dart`
- Create: `lib/features/library/presentation/book_card.dart`
- Create: `lib/features/library/application/library_controller.dart`
- Test: `test/widget/library_screen_test.dart`

**Interfaces:**
- Consumes: Database books table, cover images from storage
- Produces: Library UI showing imported books with covers, titles, authors

- [ ] **Step 1: Write failing widget test for library display**

```dart
// test/widget/library_screen_test.dart
testWidgets('displays imported books in grid', (tester) async {
  // Seed database with test books
  await tester.pumpWidget(createTestLibrary());
  
  expect(find.text('Test Book 1'), findsOneWidget);
  expect(find.text('Test Book 2'), findsOneWidget);
});
```

- [ ] **Step 2: Implement LibraryController**

Riverpod controller that watches books table and provides sorted/filtered list.

- [ ] **Step 3: Implement LibraryScreen with grid layout**

Use `GridView` or `SliverGrid` for responsive book display. Each card shows:
- Cover image (or placeholder if missing)
- Title (truncated if long)
- Author
- Reading progress indicator (if started)
- Last opened date

- [ ] **Step 4: Implement BookCard widget**

Material 3 card with cover image, text overlay, tap handler to open reader.

- [ ] **Step 5: Run tests to verify they pass**

```bash
flutter test test/widget/library_screen_test.dart
```

Expected: All PASS

- [ ] **Step 6: Manual checkpoint - Test library UI**

```bash
flutter run
```

**Checkpoint:**
- Library shows all imported books
- Covers display correctly
- Titles and authors are readable
- Tapping a book navigates to reader
- Grid adapts to different screen sizes (test on tablet if available)

- [ ] **Step 7: Commit library screen**

```bash
git add lib/features/library/ test/widget/library_screen_test.dart
git commit -m "Implement library screen with book grid and cover display"
```

---

### Task 3.6: Connect Reader to EPUB Content

**Files:**
- Modify: `lib/features/reader/presentation/rsvp_reader_screen.dart`
- Create: `lib/features/reader/application/epub_reader_controller.dart`
- Test: `test/integration/epub_reading_test.dart`

**Interfaces:**
- Consumes: EPUB parser, WordTokenizer, TimingEngine, ProgressRepository
- Produces: Reader that displays actual book content from EPUB files

- [ ] **Step 1: Implement EpubReaderController**

Load EPUB chapter content, tokenize it, feed to TimingEngine. Handle chapter navigation (next/previous chapter).

- [ ] **Step 2: Modify reader screen to accept bookId parameter**

Use GoRouter path parameters to load specific book. Fetch from database, parse EPUB, extract current chapter.

- [ ] **Step 3: Implement HTML-to-text conversion for RSVP**

EPUB chapters contain HTML. Need to convert to clean text while preserving paragraph boundaries. Use a proper HTML parser (not regex). Options:
- `flutter_html` package (but may be heavy)
- Manual parsing with `html` package from pub.dev
- Simple tag stripping if content is mostly plain text

Start with simple approach, enhance later.

- [ ] **Step 4: Write integration test for EPUB reading**

```dart
// test/integration/epub_reading_test.dart
test('can read imported EPUB in RSVP mode', () async {
  // Import test EPUB
  // Navigate to reader
  // Verify words are displayed from actual book content
  // Verify chapter navigation works
});
```

- [ ] **Step 5: Run tests to verify they pass**

Expected: All PASS

- [ ] **Step 6: Manual checkpoint - Test reading real EPUB**

```bash
flutter run
```

**Checkpoint:**
- Import a real EPUB book
- Open in reader
- Words display correctly from book content
- Can navigate between chapters
- Progress is saved per chapter
- Closing and reopening restores to correct position
- No crashes with large books (test with 10MB+ EPUB)

- [ ] **Step 7: Commit EPUB integration**

```bash
git add lib/features/reader/ test/integration/epub_reading_test.dart
git commit -m "Connect RSVP reader to EPUB content with chapter navigation"
```

---

## Phase 4: User Experience

**Objective:** Refine the reading interface, implement customization settings, bookmarks, statistics, and accessibility features.

### Task 4.1: Implement Settings Screen

**Files:**
- Create: `lib/features/settings/presentation/settings_screen.dart`
- Create: `lib/features/settings/application/settings_controller.dart`
- Modify: `lib/core/storage/database.dart` (settings table queries)
- Test: `test/widget/settings_screen_test.dart`

**Interfaces:**
- Consumes: Settings table from database
- Produces: UI for configuring default WPM, font size, theme, ORP highlighting, etc.

- [ ] **Step 1: Write failing test for settings persistence**

```dart
// test/widget/settings_screen_test.dart
testWidgets('changing WPM setting persists', (tester) async {
  await tester.pumpWidget(createTestSettings());
  
  // Change WPM slider to 400
  await tester.drag(find.byType(Slider), Offset(100, 0));
  await tester.pump();
  
  // Navigate away and back
  // Verify setting is still 400
});
```

- [ ] **Step 2: Implement SettingsController**

Riverpod controller that reads/writes settings to database. Provide reactive streams for UI updates.

- [ ] **Step 3: Implement SettingsScreen with all options from spec section 9**

Settings to include:
- Default WPM (slider 100-1000)
- Min/Max WPM bounds
- Font size (slider)
- Font family (dropdown)
- ORP highlighting toggle
- Punctuation pause multipliers (advanced settings)
- Paragraph pause multiplier
- Automatic resume toggle
- Screen orientation preference
- Keep screen awake toggle
- Reader control visibility options
- Background/text color customization
- Theme selection (light/dark/system)

- [ ] **Step 4: Run tests to verify they pass**

Expected: All PASS

- [ ] **Step 5: Manual checkpoint - Test settings persistence**

```bash
flutter run
```

**Checkpoint:**
- Change various settings
- Close and reopen app
- Settings are restored
- Changes take effect immediately where appropriate (e.g., theme change)

- [ ] **Step 6: Commit settings screen**

```bash
git add lib/features/settings/ test/widget/settings_screen_test.dart
git commit -m "Implement comprehensive settings screen with persistence"
```

---

### Task 4.2: Implement Bookmarks Feature

**Files:**
- Create: `lib/features/bookmarks/presentation/bookmarks_list_screen.dart`
- Create: `lib/features/bookmarks/application/bookmark_controller.dart`
- Modify: `lib/core/storage/database.dart` (bookmark queries)
- Test: `test/unit/bookmarks_test.dart`

**Interfaces:**
- Consumes: Bookmarks table, current reading position
- Produces: Ability to bookmark positions, view/list bookmarks, jump to bookmark

- [ ] **Step 1: Write failing tests for bookmark CRUD**

```dart
// test/unit/bookmarks_test.dart
test('can create, list, and delete bookmarks', () async {
  final controller = BookmarkController(testDb);
  
  await controller.addBookmark(bookId: 'book1', chapterIndex: 2, wordIndex: 100, description: 'Important passage');
  
  final bookmarks = await controller.getBookmarks('book1');
  expect(bookmarks.length, 1);
  
  await controller.deleteBookmark(bookmarks[0].id);
  
  final afterDelete = await controller.getBookmarks('book1');
  expect(afterDelete.length, 0);
});
```

- [ ] **Step 2: Implement BookmarkController**

Methods for adding, listing, deleting bookmarks. Each bookmark stores bookId, chapterIndex, wordIndex, optional description, timestamp.

- [ ] **Step 3: Add bookmark button to reader UI**

Floating action button or menu item to bookmark current position. Prompt for optional description.

- [ ] **Step 4: Create bookmarks list screen**

Show all bookmarks for current book with:
- Chapter name/number
- Word preview (first few words at that position)
- Description (if provided)
- Timestamp
- Tap to jump to bookmark
- Swipe or long-press to delete

- [ ] **Step 5: Run tests to verify they pass**

Expected: All PASS

- [ ] **Step 6: Manual checkpoint - Test bookmarks workflow**

```bash
flutter run
```

**Checkpoint:**
- While reading, tap bookmark button
- Bookmark is saved with current position
- Navigate to bookmarks list
- See the bookmark listed
- Tap it to jump back to that position
- Delete a bookmark and verify it's removed

- [ ] **Step 7: Commit bookmarks feature**

```bash
git add lib/features/bookmarks/ test/unit/bookmarks_test.dart
git commit -m "Implement bookmark creation, listing, and navigation"
```

---

### Task 4.3: Implement Reading Statistics Dashboard

**Files:**
- Create: `lib/features/reading_statistics/presentation/statistics_screen.dart`
- Create: `lib/features/reading_statistics/application/statistics_controller.dart`
- Modify: `lib/core/storage/database.dart` (statistics table queries)
- Test: `test/unit/statistics_test.dart`

**Interfaces:**
- Consumes: Reading statistics table, session tracking
- Produces: Dashboard showing total reading time, words presented, completed books, average WPM

- [ ] **Step 1: Implement session tracking in reader**

Track when reading starts/stops. Record:
- Session start/end timestamps
- Words presented count
- Average WPM during session
- Book ID and chapter

Save to statistics table on session end (pause, background, or close).

- [ ] **Step 2: Write failing tests for statistics aggregation**

```dart
// test/unit/statistics_test.dart
test('aggregates reading statistics correctly', () async {
  final controller = StatisticsController(testDb);
  
  // Add mock sessions
  await controller.recordSession(bookId: 'book1', duration: 300, wordsPresented: 1500, avgWpm: 300);
  await controller.recordSession(bookId: 'book1', duration: 600, wordsPresented: 3000, avgWpm: 300);
  
  final stats = await controller.getOverallStats();
  
  expect(stats.totalReadingTimeMinutes, 15); // 900 seconds
  expect(stats.totalWordsPresented, 4500);
  expect(stats.averageWpm, 300);
});
```

- [ ] **Step 3: Implement StatisticsController**

Methods for recording sessions and aggregating stats:
- Total reading time (sum of all session durations)
- Total words presented
- Books completed (chapters finished / total chapters = 1.0)
- Books in progress (0 < progress < 1.0)
- Average WPM across all sessions
- Number of reading sessions

- [ ] **Step 4: Implement StatisticsScreen with clean dashboard**

Display stats in cards or sections:
- Total time spent reading
- Total words presented
- Books completed / in progress
- Current average speed
- Recent sessions list (optional)

Use simple charts or visual indicators if appropriate, but keep it minimal per spec.

- [ ] **Step 5: Run tests to verify they pass**

Expected: All PASS

- [ ] **Step 6: Manual checkpoint - Test statistics tracking**

```bash
flutter run
```

**Checkpoint:**
- Read for a few minutes
- Check statistics screen
- See accurate time and word count
- Read another session
- Stats update correctly
- No gamification elements (per spec)

- [ ] **Step 7: Commit statistics feature**

```bash
git add lib/features/reading_statistics/ test/unit/statistics_test.dart
git commit -m "Implement reading statistics dashboard with session tracking"
```

---

### Task 4.4: Implement Accessibility Features

**Files:**
- Modify: `lib/features/reader/presentation/rsvp_reader_screen.dart`
- Modify: `lib/features/library/presentation/library_screen.dart`
- Create: `lib/core/widgets/accessible_button.dart`
- Test: `test/widget/accessibility_test.dart`

**Interfaces:**
- Produces: Screen reader support, adequate contrast, large touch targets, reduced-motion support

- [ ] **Step 1: Add semantic labels to all interactive elements**

Use `Semantics` widget or `semanticLabel` parameter on buttons, sliders, cards. Ensure screen readers can announce:
- Button purposes ("Play", "Pause", "Next word")
- Current reading position ("Word 450 of 1000")
- WPM value ("Speed: 300 words per minute")

- [ ] **Step 2: Verify color contrast meets WCAG AA standards**

Check that text/background combinations have sufficient contrast (4.5:1 for normal text, 3:1 for large text). Adjust theme colors if needed.

- [ ] **Step 3: Ensure minimum touch target sizes**

All interactive elements should be at least 48x48 dp per Material Design guidelines. Test on small screens.

- [ ] **Step 4: Respect reduced-motion preference**

Check `MediaQuery.of(context).disableAnimations` and disable word transition animations when true. Use instant transitions instead of fades/slides.

- [ ] **Step 5: Write accessibility widget tests**

```dart
// test/widget/accessibility_test.dart
testWidgets('reader controls have semantic labels', (tester) async {
  await tester.pumpWidget(createTestReader());
  
  final playButton = find.bySemanticsLabel('Play');
  expect(playButton, findsOneWidget);
});
```

- [ ] **Step 6: Run tests with screen reader enabled (manual)**

**Checkpoint:**
- Enable TalkBack (Android) or VoiceOver (iOS)
- Navigate through app
- All elements are announced clearly
- Can perform all actions via screen reader
- No focus traps or inaccessible elements

- [ ] **Step 7: Commit accessibility improvements**

```bash
git add lib/ test/widget/accessibility_test.dart
git commit -m "Implement accessibility features: semantic labels, contrast, touch targets"
```

---

### Task 4.5: Implement Responsive Layouts for Tablets

**Files:**
- Modify: `lib/features/library/presentation/library_screen.dart`
- Modify: `lib/features/reader/presentation/rsvp_reader_screen.dart`
- Test: `test/widget/responsive_layout_test.dart`

**Interfaces:**
- Produces: Layouts that adapt to phone, tablet, and foldable screen sizes

- [ ] **Step 1: Implement breakpoint-based layout switching**

Use `LayoutBuilder` or media queries to detect screen width:
- Small (< 600dp): Single column, compact controls
- Medium (600-840dp): Two columns, expanded controls  
- Large (> 840dp): Three+ columns, full control panel

- [ ] **Step 2: Adjust library grid for tablets**

On tablets, show more books per row. Increase cover image size. Consider list view option for better scanning.

- [ ] **Step 3: Adjust reader layout for tablets**

Larger font sizes on bigger screens. More space around ORP display. Side-by-side controls and reading area if appropriate.

- [ ] **Step 4: Write responsive layout tests**

```dart
// test/widget/responsive_layout_test.dart
testWidgets('library shows 2 columns on tablet', (tester) async {
  await tester.binding.setSurfaceSize(Size(800, 1200)); // Tablet size
  
  await tester.pumpWidget(createTestLibrary());
  
  // Verify grid has 2 columns
  final grid = tester.widget<GridView>(find.byType(GridView));
  expect(grid.gridDelegate.axisCount, 2);
});
```

- [ ] **Step 5: Manual checkpoint - Test on different screen sizes**

If available, test on:
- Small phone (5" or less)
- Large phone (6"+)
- Tablet (7-10")
- Foldable device (if accessible)

**Checkpoint:**
- App looks good on all screen sizes
- No overflow errors or clipped content
- Touch targets remain accessible
- Reading experience is comfortable on tablets

- [ ] **Step 6: Commit responsive layouts**

```bash
git add lib/ test/widget/responsive_layout_test.dart
git commit -m "Implement responsive layouts for phones and tablets"
```

---

## Phase 5: Cross-Platform Hardening

**Objective:** Test and fix platform-specific behaviors, optimize performance, handle edge cases.

### Task 5.1: Implement Android Lifecycle Handling

**Files:**
- Create: `lib/core/platform/implementations/android_lifecycle.dart`
- Modify: `lib/features/reader/application/epub_reader_controller.dart`
- Test: Manual testing on Android device

**Interfaces:**
- Consumes: ApplicationLifecycle interface from Task 1.6
- Produces: Correct behavior when app is backgrounded/killed on Android

- [ ] **Step 1: Implement AndroidLifecycle using WidgetsBindingObserver**

Listen to `AppLifecycleState` changes:
- `paused`: Save progress immediately, stop timing engine
- `resumed`: Restore state, optionally auto-resume playback
- `detached`: Final save before process termination

- [ ] **Step 2: Integrate lifecycle handling into reader controller**

On pause/background:
- Stop TimingEngine
- Save current position to database
- Disable keep-screen-awake if enabled

On resume:
- Reload book and chapter if needed
- Restore to saved position
- Optionally auto-resume (based on settings)

- [ ] **Step 3: Manual checkpoint - Test Android lifecycle**

```bash
flutter run
```

**Checkpoint:**
- Start reading a book
- Press home button (app goes to background)
- Wait 30 seconds
- Return to app
- Reading position is preserved
- No duplicate timers or playback issues
- Kill app completely (swipe from recents)
- Reopen app
- Position is still correct

- [ ] **Step 4: Commit Android lifecycle handling**

```bash
git add lib/core/platform/implementations/android_lifecycle.dart lib/features/reader/
git commit -m "Implement Android lifecycle handling with progress preservation"
```

---

### Task 5.2: Implement iOS Lifecycle Handling

**Files:**
- Create: `lib/core/platform/implementations/ios_lifecycle.dart`
- Modify: `ios/Runner/AppDelegate.swift` (if native hooks needed)
- Test: Manual testing on iOS device/simulator

**Interfaces:**
- Consumes: ApplicationLifecycle interface, iOS-specific lifecycle events
- Produces: Correct behavior when iOS suspends/terminates app

- [ ] **Step 1: Research iOS lifecycle differences**

iOS is more aggressive about terminating backgrounded apps. Key considerations:
- App may be suspended without warning
- No guarantee of `paused` event before termination
- Must save state frequently (not just on pause)
- Background execution is limited (don't rely on it)

- [ ] **Step 2: Implement frequent auto-save on iOS**

In addition to lifecycle-based saving, implement periodic saves every N words or every M seconds while reading. This ensures progress is saved even if app is terminated unexpectedly.

- [ ] **Step 3: Test on iOS simulator**

```bash
flutter run -d ios
```

**Checkpoint:**
- Start reading
- Press home button (simulates backgrounding)
- Wait, then return to app
- Position is preserved
- Force quit app from app switcher
- Reopen app
- Position is still correct (thanks to frequent auto-save)

- [ ] **Step 4: Document iOS-specific behaviors**

Create `docs/architecture/ios-lifecycle-notes.md` documenting:
- When saves occur
- What state is preserved
- Known limitations
- Testing procedures

- [ ] **Step 5: Commit iOS lifecycle handling**

```bash
git add lib/core/platform/implementations/ios_lifecycle.dart docs/architecture/ios-lifecycle-notes.md
git commit -m "Implement iOS lifecycle handling with frequent auto-save"
```

---

### Task 5.3: Optimize Performance for Large EPUB Files

**Files:**
- Modify: `lib/features/epub_import/application/epub_parser_service.dart`
- Modify: `lib/features/reader/application/epub_reader_controller.dart`
- Test: `test/performance/large_epub_test.dart`

**Interfaces:**
- Consumes: epub_pro lazy loading APIs
- Produces: Efficient memory usage and fast loading for books >20MB

- [ ] **Step 1: Create large test EPUB fixture**

Find or create a large EPUB file (50MB+) for performance testing. Add to `test/fixtures/large/` (consider .gitignore for large files).

- [ ] **Step 2: Profile memory usage during import**

Use Flutter DevTools to monitor memory while importing large EPUB:
- Check peak memory during parsing
- Verify lazy loading is working (not loading entire book into memory)
- Look for memory leaks after import completes

- [ ] **Step 3: Optimize if needed**

If memory issues found:
- Ensure using `EpubReader.openBook()` instead of `readBook()`
- Load chapters on-demand, not all at once
- Clear references to parsed content when navigating away
- Consider chunking very large books

- [ ] **Step 4: Test reading performance**

Profile the reader with large EPUB:
- Check frame rate during word transitions (should be 60fps)
- Monitor memory during extended reading session
- Verify no UI jank or stuttering

- [ ] **Step 5: Write performance test**

```dart
// test/performance/large_epub_test.dart
test('large EPUB loads within acceptable time', () async {
  final bytes = await loadLargeTestEpub(); // 50MB file
  
  final stopwatch = Stopwatch()..start();
  final book = await parser.parse(bytes);
  stopwatch.stop();
  
  expect(stopwatch.elapsedMilliseconds, lessThan(5000)); // Under 5 seconds
  expect(book.chapters.length, greaterThan(0));
});
```

- [ ] **Step 6: Commit performance optimizations**

```bash
git add lib/features/epub_import/ lib/features/reader/ test/performance/
git commit -m "Optimize EPUB parsing and reading for large files"
```

---

### Task 5.4: Implement Error Handling and User Feedback

**Files:**
- Create: `lib/core/utilities/error_handler.dart`
- Modify: Various feature screens
- Test: `test/unit/error_handling_test.dart`

**Interfaces:**
- Produces: Consistent error handling with user-friendly messages

- [ ] **Step 1: Define error types and messages**

Create sealed class or enum for common errors:
- `ImportError`: File not valid EPUB, corrupted file, storage full
- `ReadingError`: Chapter failed to load, invalid position
- `DatabaseError`: Save failed, constraint violation
- `PermissionError`: Storage access denied

Map each to user-friendly message.

- [ ] **Step 2: Implement ErrorHandler utility**

Centralized error handling that:
- Logs errors for debugging (but doesn't expose to users)
- Shows appropriate snackbar/dialog based on error type
- Provides retry options where applicable

- [ ] **Step 3: Add error handling to all async operations**

Wrap database calls, file operations, EPUB parsing in try-catch blocks. Use ErrorHandler to display messages.

- [ ] **Step 4: Write tests for error scenarios**

```dart
// test/unit/error_handling_test.dart
test('invalid EPUB shows user-friendly error', () async {
  final invalidBytes = Uint8List.fromList([1, 2, 3]); // Not a real EPUB
  
  expect(
    () => parser.parse(invalidBytes),
    throwsA(isA<ImportError>()),
  );
});
```

- [ ] **Step 5: Manual checkpoint - Test error scenarios**

**Checkpoint:**
- Try importing non-EPUB file (e.g., .txt renamed to .epub)
- See clear error message
- App doesn't crash
- Can try again with valid file
- Simulate storage full condition (if possible)
- See appropriate error message

- [ ] **Step 6: Commit error handling**

```bash
git add lib/core/utilities/ test/unit/error_handling_test.dart
git commit -m "Implement comprehensive error handling with user feedback"
```

---

### Task 5.5: Battery and Resource Optimization

**Files:**
- Modify: `lib/features/reader/application/epub_reader_controller.dart`
- Create: `lib/core/services/battery_optimizer.dart`
- Test: Manual testing with battery monitoring

**Interfaces:**
- Produces: Low battery consumption during reading sessions

- [ ] **Step 1: Implement efficient timing mechanism**

Verify TimingEngine doesn't cause excessive CPU wake-ups:
- Use Ticker instead of multiple Timers if possible
- Batch UI updates where appropriate
- Avoid unnecessary rebuilds

- [ ] **Step 2: Optimize screen usage**

- Respect keep-screen-awake setting (don't force it on)
- Dim screen slightly during inactivity (optional)
- Release wakelocks when app backgrounds

- [ ] **Step 3: Test battery consumption**

Use Android Battery Historian or iOS Instruments to measure:
- Battery drain per hour of reading
- CPU usage during playback
- Memory footprint over time

Compare against baseline (e.g., other reading apps).

- [ ] **Step 4: Optimize based on findings**

If battery drain is high:
- Reduce animation frequency
- Lower refresh rate if possible
- Optimize word transition rendering
- Consider batching progress saves less frequently

- [ ] **Step 5: Commit optimizations**

```bash
git add lib/core/services/battery_optimizer.dart lib/features/reader/
git commit -m "Optimize battery consumption and resource usage"
```

---

## Phase 6: Release Preparation

**Objective:** Prepare for Android release, then iOS release. Create documentation and signing configurations.

### Task 6.1: Configure Android Release Build

**Files:**
- Modify: `android/app/build.gradle`
- Create: `android/key.properties` (template, not committed)
- Generate: Signing key (manual step)
- Test: `test/integration/release_build_test.dart`

**Interfaces:**
- Produces: Signed release APK/AAB ready for distribution

- [ ] **Step 1: Configure build.gradle for release**

Set up:
- Application ID (e.g., `com.rsvpreader.app`)
- Version code and name
- Min SDK version (21 or higher)
- Target SDK version (latest)
- ProGuard/R8 rules if needed

- [ ] **Step 2: Generate signing key**

```bash
keytool -genkey -v -keystore ~/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

**Important:** Store keystore securely, never commit to git.

- [ ] **Step 3: Create key.properties template**

```properties
# android/key.properties (DO NOT COMMIT)
storePassword=<password>
keyPassword=<password>
keyAlias=upload
storeFile=<path-to-keystore>
```

Add to `.gitignore`.

- [ ] **Step 4: Configure Gradle to use signing config**

Update `build.gradle` to read from `key.properties` and apply signing config to release build type.

- [ ] **Step 5: Build release APK**

```bash
flutter build apk --release
```

Expected: Signed APK generated in `build/app/outputs/flutter-apk/app-release.apk`

- [ ] **Step 6: Test release build on device**

Install and test the release APK:
- Verify all features work
- Check performance is good
- No debug banners or warnings
- App icon and name display correctly

- [ ] **Step 7: Build App Bundle (for Play Store)**

```bash
flutter build appbundle --release
```

Expected: AAB generated in `build/app/outputs/bundle/release/app-release.aab`

- [ ] **Step 8: Commit release configuration**

```bash
git add android/app/build.gradle .gitignore
git commit -m "Configure Android release build with signing"
```

---

### Task 6.2: Configure iOS Release Build

**Files:**
- Modify: `ios/Runner.xcodeproj/project.pbxproj` (via Xcode)
- Create: `docs/architecture/ios-release-checklist.md`
- Test: Manual build and test on iOS device

**Interfaces:**
- Produces: iOS release build ready for App Store submission

- [ ] **Step 1: Configure signing in Xcode**

Open `ios/Runner.xcworkspace` in Xcode:
- Select Runner target
- Go to Signing & Capabilities
- Configure team and provisioning profile
- Set bundle identifier (e.g., `com.rsvpreader.app`)

- [ ] **Step 2: Configure build settings**

Set:
- Deployment target (iOS 14.0+)
- Device family (iPhone + iPad)
- Supported orientations
- App icon assets
- Launch screen configuration

- [ ] **Step 3: Build release for testing**

```bash
flutter build ios --release --no-codesign
```

Or build directly in Xcode for device testing.

- [ ] **Step 4: Test on physical iOS device**

Install and test:
- All features work correctly
- Performance is smooth
- No crashes or issues
- App icon and name correct

- [ ] **Step 5: Document iOS release process**

Create checklist covering:
- Certificate and provisioning profile setup
- Archive and upload process
- App Store Connect configuration
- Required metadata and screenshots
- Review guidelines compliance

- [ ] **Step 6: Commit iOS configuration**

```bash
git add ios/ docs/architecture/ios-release-checklist.md
git commit -m "Configure iOS release build settings"
```

---

### Task 6.3: Create User Documentation

**Files:**
- Create: `README.md`
- Create: `docs/USER_GUIDE.md`
- Create: `docs/PRIVACY_POLICY.md`
- Create: `CHANGELOG.md`

**Interfaces:**
- Produces: Complete documentation for users and developers

- [ ] **Step 1: Write README.md**

Include:
- Project description
- Features list
- Screenshots (if available)
- Installation instructions
- Development setup
- Architecture overview (link to docs)
- Contributing guidelines
- License

- [ ] **Step 2: Write USER_GUIDE.md**

Cover:
- How to import books
- How to use the reader
- Understanding ORP and WPM
- Customizing settings
- Using bookmarks
- Viewing statistics
- Troubleshooting common issues

- [ ] **Step 3: Write PRIVACY_POLICY.md**

Emphasize:
- No data collection
- Offline-first design
- Local storage only
- No analytics or tracking
- No account required
- Open source commitment

- [ ] **Step 4: Create CHANGELOG.md**

Document version history following semantic versioning:
- Initial release (v1.0.0)
- Features added
- Bug fixes
- Known issues

- [ ] **Step 5: Commit documentation**

```bash
git add README.md docs/ CHANGELOG.md
git commit -m "Add comprehensive user and developer documentation"
```

---

### Task 6.4: Final Testing and Polish

**Files:**
- Various (bug fixes)
- Test: Full regression test suite

**Interfaces:**
- Consumes: All previous phases
- Produces: Production-ready application

- [ ] **Step 1: Run full test suite**

```bash
flutter test
flutter analyze
```

Expected: All tests pass, no analyzer errors

- [ ] **Step 2: Manual testing checklist**

Test all Definition of Done items from spec section 17:
1. ✅ Install and launch application
2. ✅ Import EPUB book
3. ✅ View book in library
4. ✅ Open and read one word at a time
5. ✅ Fixed ORP reading position
6. ✅ Adjust WPM during playback
7. ✅ Punctuation and paragraph pauses
8. ✅ Pause and resume
9. ✅ Navigate between chapters
10. ✅ Close and reopen without losing progress
11. ✅ Customize reader
12. ✅ Use entirely offline

- [ ] **Step 3: Cross-platform verification**

Test on:
- Android phone (various sizes)
- Android tablet (if available)
- iOS simulator
- iOS physical device (if available)

Verify platform-specific features work correctly on each.

- [ ] **Step 4: Performance validation**

- Test with large EPUB files (>50MB)
- Monitor memory usage during extended sessions
- Verify smooth 60fps word transitions
- Check battery consumption is reasonable

- [ ] **Step 5: Accessibility audit**

- Test with screen readers (TalkBack/VoiceOver)
- Verify color contrast meets standards
- Check touch target sizes
- Test reduced-motion mode

- [ ] **Step 6: Fix any issues found**

Address bugs, polish UI, improve performance as needed.

- [ ] **Step 7: Tag release version**

```bash
git tag -a v1.0.0 -m "Initial release"
git push origin v1.0.0
```

- [ ] **Step 8: Final commit**

```bash
git add .
git commit -m "Final polish and bug fixes for v1.0.0 release"
```

---

## Recovery Checkpoints

If an implementation session ends unexpectedly, use these checkpoints to resume:

### After Phase 1 (Foundation)
- **State:** Project structure established, dependencies installed, navigation working, themes configured, database schema defined, both platforms compile
- **Next:** Begin Phase 2 (RSVP Engine)
- **Verification:** `flutter build apk --debug` and `flutter build ios --debug --no-codesign` both succeed

### After Phase 2 (RSVP Engine)
- **State:** Word tokenizer, ORP calculator, timing engine implemented; basic reader UI working with sample text; playback controls functional; progress tracking works
- **Next:** Begin Phase 3 (EPUB Library)
- **Verification:** Can read sample text with proper ORP alignment and timing

### After Phase 3 (EPUB Library)
- **State:** EPUB import workflow complete; library displays books; reader connected to real EPUB content; chapter navigation works
- **Next:** Begin Phase 4 (User Experience)
- **Verification:** Can import real EPUB and read it in RSVP mode

### After Phase 4 (User Experience)
- **State:** Settings, bookmarks, statistics implemented; accessibility features added; responsive layouts working
- **Next:** Begin Phase 5 (Cross-Platform Hardening)
- **Verification:** All core features functional on Android

### After Phase 5 (Cross-Platform Hardening)
- **State:** Lifecycle handling complete for both platforms; performance optimized; error handling robust
- **Next:** Begin Phase 6 (Release Preparation)
- **Verification:** App works correctly through full lifecycle events on both platforms

### After Phase 6 (Release Preparation)
- **State:** Release builds configured and tested; documentation complete; all tests passing
- **Next:** Submit to app stores or distribute directly
- **Verification:** Release APK/AAB and iOS archive build successfully and pass testing

---

## Notes for Implementing Agents

1. **Work incrementally:** Complete each task fully before moving to the next. Commit after each task.

2. **Test frequently:** Run `flutter analyze` and relevant tests after each significant change.

3. **Don't skip manual checkpoints:** These catch issues that automated tests miss, especially platform-specific behaviors.

4. **Document decisions:** If you make architectural choices not specified in the plan, document them in `docs/architecture/`.

5. **Handle errors gracefully:** The spec emphasizes polish and premium feel. Error states should be as thoughtful as happy paths.

6. **Prioritize the reading experience:** The RSVP engine is the product. Everything else supports it. If time-constrained, ensure the core reading loop is solid.

7. **Cross-platform from day one:** Don't write Android-only code even when developing on Android. Use the platform abstractions defined in Task 1.6.

8. **Memory matters:** Large EPUB files are a real concern. Use lazy loading and profile memory usage regularly.

9. **Timing accuracy is critical:** Users will notice if WPM drifts or pauses feel wrong. Test timing thoroughly.

10. **Ask when uncertain:** If a task is ambiguous or conflicts with reality, document the question and make a reasonable choice rather than stopping work.

---

**End of Implementation Plan**