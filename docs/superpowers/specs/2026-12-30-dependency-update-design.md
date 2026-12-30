# Dependency Update Plan - MonoWord RSVP Reader

## Executive Summary

This plan outlines the migration of MonoWord's dependencies to their latest stable versions, with a focus on two major version upgrades: **flutter_riverpod 2.6.1 → 3.5.0** and **drift 2.18.0 → 2.36.0**. Both upgrades involve breaking changes that require code migration and thorough testing.

**Current State:**
- Flutter SDK: 3.50.4 (Dart 3.14.4) - ✅ Latest stable
- material_ui: 1.14.0 - ✅ Already migrated from flutter/material.dart
- go_router: 18.2.1 - ✅ Latest stable
- Total Dart files: 39
- Current analyzer status: ✅ No issues found

---

## Phase 1: Safe Updates (Low Risk)

### 1.1 Update Transitive Dependencies

**Goal:** Update packages that have newer versions available but are currently constrained by pubspec.yaml.

**Packages to update:**
- `archive`: 4.8.0 → 4.8.3
- `image`: 4.14.0 → 4.15.1
- `material_color_utilities`: 0.13.0 → 0.13.1
- `native_toolchain_c`: 0.19.3 → 0.19.7
- `objective_c`: 9.5.0 → 9.6.4
- `sqlite3`: 3.9.4 → 3.9.5
- `test_api`: 0.7.14 → 0.7.16

**Action:**
```bash
flutter pub upgrade
```

**Verification:**
- Run `flutter analyze` - must show "No issues found!"
- Run `flutter test` - all tests must pass
- No code changes expected (these are transitive dependencies)

**Estimated Time:** 15 minutes

---

## Phase 2: Drift Update (Low Risk - No Migration Needed)

### 2.1 Update Drift Packages

**Current:** drift 2.18.0, drift_dev 2.18.0  
**Target:** drift ^2.36.0, drift_dev ^2.36.0

**Note:** Since the app hasn't been released, no database migration is needed. We can update directly.

**Action:**
1. Update pubspec.yaml:
   ```yaml
   dependencies:
     drift: ^2.36.0
   
   dev_dependencies:
     drift_dev: ^2.36.0
   ```

2. Run code generation:
   ```bash
   flutter packages pub run build_runner build --delete-conflicting-outputs
   ```

3. Check for any API changes in database.dart (minimal expected)

**Files to Review:**
- `/lib/core/storage/database.dart` - Main database class
- `/lib/core/storage/database.g.dart` - Generated code (will be regenerated)

**Verification:**
- Run `flutter analyze` - must show "No issues found!"
- Run `flutter test` - all database tests must pass

**Estimated Time:** 30 minutes

---

## Phase 3: Riverpod 3.x Migration (Medium Risk - No Migration Needed)

### 3.1 Overview of Changes

**Current:** flutter_riverpod 2.6.1, riverpod 2.6.1  
**Target:** flutter_riverpod ^3.5.0, riverpod ^3.5.0

**Key Changes in Riverpod 3.x:**
1. **StateNotifier/StateNotifierProvider moved to legacy imports**
   - Must import from `package:flutter_riverpod/legacy.dart`
   - Recommended: Migrate to Notifier API (better long-term)

2. **Ref subclasses removed**
   - All providers now use `Ref` directly instead of typed refs

3. **Automatic retry enabled by default**
   - Providers retry up to 10 times on failure
   - Can be disabled via `retry` parameter

4. **All providers use == for filtering updates**
   - May affect StreamProvider/StreamNotifier behavior

Since the app hasn't been released, we can migrate directly to the new Notifier API without worrying about backward compatibility.

### 3.2 Migration Strategy: Full Migration to Notifier API (Recommended)

**Why migrate to Notifier API?**
- Future-proof - StateNotifier is deprecated
- Better alignment with Riverpod best practices
- Cleaner code with less boilerplate
- Since app isn't released, no migration burden

**Controllers to Migrate:**

1. **LibraryController** (`/lib/features/library/application/library_controller.dart`)
   - Current: `StateNotifier<LibraryState>`
   - Target: `Notifier<LibraryState>`

2. **EpubReaderController** (`/lib/features/reader/application/epub_reader_controller.dart`)
   - Current: `StateNotifier<EpubReaderState>`
   - Target: `Notifier<EpubReaderState>`

3. **SettingsController** (`/lib/features/settings/application/settings_controller.dart`)
   - Current: `StateNotifier<UserSettings>`
   - Target: `Notifier<UserSettings>`

4. **BookmarkController** (`/lib/features/bookmarks/application/bookmark_controller.dart`)
   - Current: `StateNotifier<List<Bookmark>>`
   - Target: `Notifier<List<Bookmark>>`

5. **StatisticsController** (`/lib/features/reading_statistics/application/statistics_controller.dart`)
   - Current: `StateNotifier<List<ReadingSession>>`
   - Target: `Notifier<List<ReadingSession>>`

### 3.3 Migration Pattern Example

**Before (StateNotifier):**
```dart
class LibraryController extends StateNotifier<LibraryState> {
  LibraryController(this._db) : super(const LibraryState(books: [], isLoading: false));
  
  final AppDatabase _db;
  
  Future<void> loadBooks() async {
    state = state.copyWith(isLoading: true);
    final books = await _db.getAllBooks();
    state = state.copyWith(books: books, isLoading: false);
  }
}

final libraryControllerProvider = StateNotifierProvider<LibraryController, LibraryState>((ref) {
  final db = ref.watch(databaseProvider);
  return LibraryController(db);
});
```

**After (Notifier):**
```dart
class LibraryController extends Notifier<LibraryState> {
  @override
  LibraryState build() => const LibraryState(books: [], isLoading: false);
  
  AppDatabase get _db => ref.watch(databaseProvider);
  
  Future<void> loadBooks() async {
    state = state.copyWith(isLoading: true);
    final books = await _db.getAllBooks();
    state = state.copyWith(books: books, isLoading: false);
  }
}

final libraryControllerProvider = NotifierProvider<LibraryController, LibraryState>(LibraryController.new);
```

### 3.4 Migration Steps

**Step 1: Update Dependencies**
```yaml
dependencies:
  flutter_riverpod: ^3.5.0
  riverpod: ^3.5.0
```

**Step 2: Run Initial Analysis**
```bash
flutter pub get
flutter analyze
```
This will show all compilation errors from breaking changes.

**Step 3: Migrate Controllers One at a Time**

For each controller:
1. Change base class from `StateNotifier<T>` to `Notifier<T>`
2. Replace constructor with `build()` method
3. Update provider from `StateNotifierProvider` to `NotifierProvider`
4. Remove explicit state initialization (move to `build()`)
5. Update any `ref` usage if needed

**Step 4: Test Each Migration**

After each controller migration:
```bash
flutter analyze
flutter test test/features/[feature_name]/
```

**Step 5: Full Integration Testing**
```bash
flutter analyze
flutter test
flutter test integration_test/emulator_full_ui_test.dart -d emulator-5554
```

### 3.5 Additional Considerations

**Auto-retry Behavior:**
- Riverpod 3.x automatically retries failed providers up to 10 times
- For database operations, this might cause unexpected behavior
- Consider disabling for critical operations:
  ```dart
  final myProvider = NotifierProvider<MyNotifier, MyState>(
    MyNotifier.new,
    retry: (retryCount, error) => null, // Never retry
  );
  ```

**Ref.mounted Checks:**
- After any `await` in a provider, check `if (!ref.mounted) return;`
- Prevents using disposed providers

### 3.6 Verification Checklist

- [ ] All controllers migrated to Notifier API
- [ ] `flutter analyze` shows "No issues found!"
- [ ] All unit tests pass: `flutter test`
- [ ] Integration tests pass on emulator
- [ ] Manual testing of all features:
  - [ ] Library screen loads books
  - [ ] Can open and read EPUB files
  - [ ] Progress is saved and restored
  - [ ] Bookmarks work correctly
  - [ ] Settings persist across app restarts
  - [ ] Statistics are recorded

**Estimated Time:** 3-4 hours (including thorough testing)

---

## Phase 4: Final Verification

### 4.1 Complete Test Suite

```bash
# Static analysis
flutter analyze

# Unit and widget tests
flutter test

# Integration tests on emulator
flutter test integration_test/emulator_full_ui_test.dart -d emulator-5554

# Build verification
flutter build apk --debug
flutter build ios --debug --no-codesign
```

### 4.2 Performance Testing

- Test with large EPUB files (20MB+)
- Monitor memory usage during reading sessions
- Verify smooth 60fps during word transitions
- Check database query performance

### 4.3 Manual QA Checklist

- [ ] App launches successfully
- [ ] Can import EPUB files
- [ ] Library displays all books correctly
- [ ] Reading works smoothly at various WPM settings
- [ ] Progress saves and restores correctly
- [ ] Bookmarks can be created and deleted
- [ ] Settings persist across app restarts
- [ ] Statistics are recorded accurately
- [ ] Dark mode works correctly
- [ ] All navigation flows work

---

## Risk Mitigation

### Rollback Strategy

If issues arise:
1. Keep git branches for each phase
2. Can revert to previous state with `git checkout`
3. Document any workarounds or known issues

### Testing Priorities

1. **Critical Path:** Library → Open Book → Read → Save Progress
2. **Data Integrity:** Database operations, bookmark persistence
3. **User Experience:** Smooth reading, no crashes, proper error handling

### Known Risks

1. **Riverpod Migration Complexity**
   - 5 controllers to migrate
   - Potential subtle behavior changes
   - Mitigation: Migrate one at a time, test thoroughly

2. **Third-party Package Compatibility**
   - Some packages may not be compatible with new versions
   - Mitigation: Check pub.dev for compatibility before updating

---

## Timeline Estimate

| Phase | Task | Estimated Time | Risk Level |
|-------|------|----------------|------------|
| 1 | Safe updates | 15 min | Low |
| 2 | Drift update | 30 min | Low |
| 3 | Riverpod migration | 3-4 hours | Medium |
| 4 | Final verification | 1 hour | Low |
| **Total** | | **4.5-6 hours** | |

---

## Success Criteria

✅ All dependencies updated to latest stable versions  
✅ `flutter analyze` shows "No issues found!"  
✅ All tests pass (unit, widget, integration)  
✅ App builds successfully for Android and iOS  
✅ Manual QA passes all checklist items  
✅ No regressions in existing functionality  
✅ Performance is equal or better than before  

---

## Next Steps

1. Review this plan and approve the approach
2. Create a git branch for the dependency updates
3. Execute Phase 1 (safe updates)
4. Execute Phase 2 (drift migration)
5. Execute Phase 3 (riverpod migration)
6. Execute Phase 4 (final verification)
7. Commit changes with clear message
8. Create PR or merge to main

---

## References

- [Riverpod 3.0 Migration Guide](https://riverpod.dev/docs/3.0_migration)
- [Drift Changelog](https://pub.dev/packages/drift/changelog)
- [Flutter Material UI Migration](https://docs.flutter.dev/release/breaking-changes/material-ui-and-cupertino-ui)
- [AGENTS.md - Project Development Guidelines](./AGENTS.md)