# iOS Lifecycle Handling Notes

## Overview

iOS is more aggressive about terminating backgrounded apps than Android. The system may suspend or terminate an app without warning, especially when:
- Memory pressure is high
- Battery is low
- App has been in background for an extended period
- System needs resources for foreground apps

This document describes how the RSVP Reader handles iOS lifecycle events to ensure reading progress is never lost.

## Strategy: Frequent Auto-Save

Unlike Android, where we can rely primarily on lifecycle events (`paused`, `resumed`), iOS requires a **belt-and-suspenders approach**:

1. **Lifecycle-based saves**: Save on `paused`, `inactive`, and `detached` states
2. **Time-based auto-save**: Save every 30 seconds while reading
3. **Word-count-based auto-save**: Save every 50 words while reading

This ensures that even if the app is terminated unexpectedly, at most 30 seconds or 50 words of progress will be lost.

## Implementation Details

### IosLifecycle Class

The `IosLifecycle` class implements `WidgetsBindingObserver` and provides:

- **Automatic timer-based saves**: Configurable interval (default: 30 seconds)
- **Word threshold saves**: Configurable threshold (default: 50 words)
- **Lifecycle event handling**: Responds to all relevant iOS lifecycle states
- **Reading state tracking**: Knows when reading is active to avoid unnecessary saves

### Lifecycle Events Handled

| State | Action | Reason |
|-------|--------|--------|
| `paused` | Save immediately, stop reading flag | App going to background - may be terminated soon |
| `resumed` | Call resume callback | App returning to foreground - restore state |
| `inactive` | Save if reading | App in transition (e.g., incoming call) - precautionary save |
| `detached` | Save immediately | Final warning before termination |
| `hidden` | Save if reading | App hidden but not paused (iPad split-screen) |

### Auto-Save Triggers

1. **Time-based**: Timer fires every 30 seconds while `_isReading == true`
2. **Word-based**: After every 50 words presented while `_isReading == true`
3. **Lifecycle-based**: On any state change that indicates potential termination

## State Preservation

The following state is saved:
- Current book ID
- Current chapter index
- Current word index within chapter
- Timestamp of last save

This allows the app to restore the exact reading position when reopened.

## Known Limitations

1. **No background execution**: iOS does not allow extended background execution for this type of app. We cannot continue reading in the background.

2. **Maximum data loss**: In the worst case (app terminated between saves), up to 30 seconds or 50 words of progress may be lost. This is acceptable for a reading app.

3. **No guarantee of `paused` event**: iOS may terminate the app without sending a `paused` event first. The frequent auto-save strategy mitigates this.

4. **Memory pressure**: Under extreme memory pressure, iOS may terminate the app instantly. Auto-save reduces but does not eliminate data loss risk.

## Testing Procedures

### Simulator Testing

1. **Background/Resume Test**:
   - Start reading a book
   - Press Home button (or swipe up on devices without Home button)
   - Wait 10-30 seconds
   - Return to app
   - Verify reading position is preserved

2. **Force Quit Test**:
   - Start reading a book
   - Read for at least 30 seconds or 50 words
   - Force quit app from app switcher
   - Reopen app
   - Verify reading position is restored to last auto-save point

3. **Memory Pressure Test**:
   - Start reading
   - Open other apps to create memory pressure
   - Return to RSVP Reader
   - Verify app either resumes correctly or restarts at last saved position

### Real Device Testing

Repeat all simulator tests on physical iOS devices, as real devices have different memory management and lifecycle behaviors than simulators.

## Configuration

The auto-save behavior is configurable via `IosAutoSaveConfig`:

```dart
const IosAutoSaveConfig(
  timeInterval: Duration(seconds: 30),  // Time-based save interval
  wordThreshold: 50,                     // Word-count save threshold
  saveOnBackground: true,                // Save on paused state
  saveOnInactive: true,                  // Save on inactive state
)
```

Adjust these values based on:
- **Battery life**: Longer intervals save battery
- **Data loss tolerance**: Shorter intervals reduce potential data loss
- **Storage I/O**: Less frequent saves reduce disk usage

## Best Practices

1. **Don't rely on lifecycle events alone**: Always use frequent auto-save as backup
2. **Save incrementally**: Don't wait for large batches of changes
3. **Test on real devices**: Simulator behavior differs from real devices
4. **Monitor battery impact**: Ensure auto-save doesn't drain battery excessively
5. **Handle save failures gracefully**: If a save fails, retry on next trigger

## Future Improvements

1. **Adaptive auto-save**: Adjust save frequency based on device state (battery level, memory pressure)
2. **Incremental saves**: Save only changed portions of state rather than full snapshot
3. **Background fetch integration**: Use iOS background fetch for periodic saves (limited reliability)
4. **User-configurable save frequency**: Allow users to balance battery life vs. data loss tolerance

## References

- [iOS App Lifecycle](https://developer.apple.com/documentation/uikit/app_and_environment/managing_your_app_s_life_cycle)
- [Background Execution](https://developer.apple.com/documentation/backgroundtasks)
- [Flutter App Lifecycle](https://docs.flutter.dev/development/platform-integration/app-lifecycle)
