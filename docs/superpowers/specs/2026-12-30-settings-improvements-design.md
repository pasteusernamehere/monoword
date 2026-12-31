# Settings Improvements Design

**Date:** 2026-12-30  
**Status:** Draft for approval  
**Author:** OpenCode Agent

## Intent

Clean up and properly implement several settings features in the MonoWord RSVP reader that are either incomplete, non-functional, or no longer needed. The goal is to remove unused toggles, fix broken features, and add missing implementations that improve the reading experience.

## Goals

1. **Keep Screen Awake**: Implement actual wakelock functionality during active reading only
2. **ORP Highlighting**: Make the feature visually effective using theme accent colors
3. **Automatic Resume**: Implement lifecycle-aware auto-resume when returning to app
4. **Remove unused settings**: Eliminate Show Reader Controls and WPM Bounds toggles that provide no value

## Non-Goals

- Changing the core reading algorithm or timing engine
- Modifying EPUB parsing or text extraction
- Adding new settings beyond what's specified here

## Anti-Goals

- Breaking existing tests without updating them
- Introducing regressions in currently working features
- Over-engineering lifecycle management for auto-resume

## Constraints

- Must maintain zero analyzer warnings (`flutter analyze`)
- All existing tests must pass after changes
- New features require test coverage proving they work
- Keep screen awake must only activate during active reading, not on other screens

## Current State Analysis

### 1. Keep Screen Awake
- **Status**: Setting exists in UI but has no implementation
- **Current default**: `false` (user wants `true`)
- **Location**: `settings_controller.dart` line 26, `settings_screen.dart` lines 63-69
- **Missing**: No wakelock plugin dependency, no lifecycle handling code

### 2. Show Reader Controls
- **Status**: Setting exists but has no effect
- **Issue**: The `PlaybackControls` widget exists in the codebase but is never used in `production_reader_screen.dart`. The reader screen uses its own inline controls instead.
- **Location**: `settings_controller.dart` line 27, `settings_screen.dart` lines 71-75
- **Tests**: Referenced in multiple test files but don't verify actual behavior

### 3. ORP Highlighting
- **Status**: Implemented but visually ineffective
- **Issue**: In `production_reader_screen.dart` line 344, the code passes `orpColor: Theme.of(context).colorScheme.onSurface` which is typically the same color as regular text, making highlighting invisible
- **Current behavior**: Changes font weight to bold and applies color (but color matches text)
- **Location**: `orp_word_display.dart` lines 120-128, `production_reader_screen.dart` line 344
- **Default**: `false` in settings

### 4. Automatic Resume
- **Status**: Setting exists and persists but has no implementation
- **Missing**: No `AppLifecycleState` listeners or resume logic anywhere in codebase
- **Location**: `settings_controller.dart` line 24, `settings_screen.dart` lines 56-60
- **User intent**: Auto-resume playback when user returns to app after backgrounding

### 5. WPM Bounds
- **Status**: Setting exists with UI controls but has no effect
- **Issue**: The min/max bounds are only used by `PlaybackControls` widget which isn't actually used in the production reader
- **Location**: `settings_controller.dart` lines 11-12, 37-38, 177-183; `settings_screen.dart` lines 180-220
- **Tests**: Multiple tests reference these bounds but don't verify impact on reading

## Approaches Considered

### Approach A: Minimal Changes (Rejected)
Remove all five settings without implementing anything.  
**Why rejected**: User explicitly wants Keep Screen Awake, ORP Highlighting, and Automatic Resume to work properly.

### Approach B: Full Implementation with New Dependencies (Selected)
- Add `wakelock_plus` package for screen awake functionality
- Implement proper lifecycle handling for auto-resume using Flutter's built-in `WidgetsBindingObserver`
- Fix ORP highlighting by using theme accent colors instead of text color
- Remove Show Reader Controls and WPM Bounds entirely

**Trade-offs**:
- ✅ Provides real value to users
- ✅ Uses standard Flutter patterns
- ⚠️ Adds one new dependency (`wakelock_plus`)
- ⚠️ Requires lifecycle management code in reader screen

### Approach C: Defer Implementation (Rejected)
Remove broken settings now, implement features later.  
**Why rejected**: User wants these features working, and the implementations are straightforward.

## Design Details

### 1. Keep Screen Awake Implementation

**Dependencies**: Add `wakelock_plus: ^1.8.2` to pubspec.yaml (latest stable version as of Dec 2026)

**Implementation in `production_reader_screen.dart`**:
```dart
import 'package:wakelock_plus/wakelock_plus.dart';

class _RsvpReaderScreenState extends ConsumerState<RsvpReaderScreen> {
  bool _wasReadingBeforeBackground = false;
  
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && 
        settings.autoResumeEnabled && 
        _wasReadingBeforeBackground) {
      // Auto-resume logic here
    } else if (state == AppLifecycleState.paused || 
               state == AppLifecycleState.inactive) {
      final readerState = ref.read(epubReaderControllerProvider);
      _wasReadingBeforeBackground = readerState.isReading;
    }
  }
  
  void _updateWakelock(bool shouldWake) {
    if (settings.keepScreenAwake && shouldWake) {
      WakelockPlus.enable();
    } else {
      WakelockPlus.disable();
    }
  }
}
```

**When to activate**:
- User taps "Start Reading" or play button → enable wakelock
- User pauses → disable wakelock
- User navigates away from reader screen → disable wakelock in `dispose()`
- App backgrounds → disable wakelock (system will handle it anyway)

**Default change**: Update `settings_controller.dart` line 26 from `false` to `true`

### 2. ORP Highlighting Fix

**Change in `production_reader_screen.dart` line 344**:
```dart
// Before:
orpColor: Theme.of(context).colorScheme.onSurface,

// After:
orpColor: Theme.of(context).colorScheme.primary,
```

This makes the ORP character use the theme's primary color (typically an accent color like blue, purple, etc.) which will be visually distinct from regular text color.

**Alternative considered**: Using `tertiary` or a custom highlight color, but `primary` is the most semantically appropriate for an accent element and works across all existing themes.

### 3. Automatic Resume Implementation

**Add lifecycle observer to `_RsvpReaderScreenState`**:
```dart
@override
void initState() {
  super.initState();
  WidgetsBinding.instance.addObserver(this);
  // ... existing init code
}

@override
void dispose() {
  WidgetsBinding.instance.removeObserver(this);
  WakelockPlus.disable(); // Ensure wakelock is off when leaving screen
  super.dispose();
}

@override
void didChangeAppLifecycleState(AppLifecycleState state) {
  final settings = ref.read(settingsControllerProvider);
  final readerState = ref.read(epubReaderControllerProvider);
  
  switch (state) {
    case AppLifecycleState.paused:
    case AppLifecycleState.inactive:
      // Store whether we were reading before backgrounding
      _wasReadingBeforeBackground = readerState.isReading;
      break;
      
    case AppLifecycleState.resumed:
      // Auto-resume if enabled and was reading before
      if (settings.autoResumeEnabled && _wasReadingBeforeBackground) {
        ref.read(epubReaderControllerProvider.notifier).startReading();
      }
      break;
      
    default:
      break;
  }
}
```

**Edge cases handled**:
- Only resumes if user was actively reading before backgrounding
- Respects the `autoResumeEnabled` setting
- Doesn't resume if user manually paused before backgrounding
- Cleans up observer and wakelock in `dispose()`

### 4. Remove Show Reader Controls

**Changes required**:
1. Remove from `UserSettings` class in `settings_controller.dart`:
   - Line 27: Remove `this.showReaderControls = true,` parameter
   - Line 52: Remove `final bool showReaderControls;` field
   - Lines 75, 101: Remove from `copyWith` method
   - Line 162: Remove from `_fetchSettings()` 
   - Lines 258-261: Remove `setShowReaderControls` method
   - Line 311: Remove from `resetToDefaults()`

2. Remove from `settings_screen.dart`:
   - Lines 71-75: Remove the entire `SwitchListTile` widget

3. Update tests:
   - Remove test "Advanced section has show reader controls toggle" from `settings_ui_controls_test.dart` lines 128-139
   - Remove test "showReaderControls toggles PlaybackControls visibility" from `settings_behavior_test.dart` lines 87-120
   - Update persistence test in `settings_behavior_test.dart` line 137 to not call `setShowReaderControls`

### 5. Remove WPM Bounds

**Changes required**:
1. Remove from `UserSettings` class in `settings_controller.dart`:
   - Lines 11-12: Remove `this.minWpm = 100, this.maxWpm = 1000,` parameters
   - Lines 37-38: Remove `final int minWpm; final int maxWpm;` fields
   - Lines 60-61, 83-84: Remove from `copyWith` method
   - Lines 140-141: Remove from `_fetchSettings()`
   - Lines 177-183: Remove entire `setWpmBounds` method
   - Lines 296-297: Remove from `resetToDefaults()`

2. Remove from `settings_screen.dart`:
   - Line 33: Remove `_buildWpmBounds(context, settings, controller),` call
   - Lines 180-220: Remove entire `_buildWpmBounds` method

3. Update tests:
   - Remove WPM bounds assertions from `settings_audit_test.dart` lines 15-16, 162-163
   - Update any integration tests that verify WPM bounds behavior

## Implementation Order

1. **Add dependency**: `wakelock_plus` to pubspec.yaml
2. **Remove settings first** (simpler, reduces scope):
   - Remove Show Reader Controls
   - Remove WPM Bounds
   - Update all affected tests
3. **Implement Keep Screen Awake**:
   - Add lifecycle handling
   - Wire up wakelock enable/disable
   - Change default to `true`
4. **Fix ORP Highlighting**:
   - Change color from `onSurface` to `primary`
5. **Implement Automatic Resume**:
   - Add lifecycle observer
   - Track reading state before backgrounding
   - Resume on foreground if enabled and was reading
6. **Add comprehensive tests** for all new functionality
7. **Run full test suite** and fix any failures
8. **Verify with `flutter analyze`** - must show zero issues

## Testing Strategy

**UI integration tests are mandatory for all features unless technically impossible.** Unit tests alone are insufficient for proving features work end-to-end. Every feature must have at least one integration test that exercises the actual user flow on a device or emulator.

### New Tests Required

1. **Keep Screen Awake**:
   - Verify wakelock enabled when reading starts
   - Verify wakelock disabled when paused
   - Verify wakelock disabled on screen dispose
   - Test respects setting (disabled when toggle is off)

2. **Automatic Resume**:
   - Mock app lifecycle events
   - Verify resume happens when enabled and was reading
   - Verify no resume when setting disabled
   - Verify no resume when user manually paused before backgrounding

3. **ORP Highlighting**:
   - Verify ORP character uses primary color when highlighting enabled
   - Verify regular text uses onSurface color
   - Visual regression test (optional, device-based)

### Tests to Remove/Update

- All tests referencing `showReaderControls` setting
- All tests verifying WPM bounds UI or behavior
- Update persistence tests to not include removed settings

### Cleanup: settings_audit_test.dart TODOs

The file `test/unit/settings_audit_test.dart` contains a group "Settings Audit - Unimplemented Settings" with TODO comments listing features that need implementation. As each feature is implemented in this work, the corresponding TODO entries must be removed:

- **Remove TODO #1 (autoResumeEnabled)** once automatic resume is implemented
- **Remove TODO #2 (showReaderControls)** once the setting is removed entirely  
- **Remove TODO #7 (keepScreenAwake)** once wakelock implementation is complete

The test at line 99 ("unimplemented settings are listed for future work") should be updated to remove completed items. If all items in this group are addressed, remove the entire test and any remaining TODO comments. The "Unimplemented Settings" group may need restructuring or removal entirely once all settings are wired up.

Additionally, update assertions in this file that reference removed settings:
- Lines 15-16: Remove `minWpm`/`maxWpm` assertions (WPM bounds removed)
- Line 90: Remove `showReaderControls` assertion (setting removed)
- Line 96: Update `keepScreenAwake` default from `isFalse` to `isTrue`
- Lines 162-163: Remove WPM bounds range checks

## Risks and Mitigations

**Risk**: `wakelock_plus` may have platform-specific issues  
**Mitigation**: Test on both Android and iOS emulators; add error handling around wakelock calls

**Risk**: Lifecycle observer might fire unexpectedly during navigation  
**Mitigation**: Add guards to only resume if still on reader screen; test navigation scenarios

**Risk**: Removing settings might break user expectations  
**Mitigation**: These settings have no visible effect currently, so removal won't change behavior

## Success Criteria

1. ✅ Keep Screen Awake actually prevents screen sleep during reading
2. ✅ ORP highlighting makes pivot character visually distinct
3. ✅ Automatic Resume works when returning to app
4. ✅ Show Reader Controls and WPM Bounds removed cleanly
5. ✅ All tests pass (existing + new)
6. ✅ Zero analyzer warnings
7. ✅ No regressions in existing functionality

## Open Questions

None - all requirements clarified with user:
- Auto-resume intent confirmed: resume when returning to app if was reading
- ORP highlight color: use theme accent (primary) color
- Remove Show Reader Controls and WPM Bounds: confirmed no value
