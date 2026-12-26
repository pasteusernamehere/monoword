# Library Persistence - Manual Testing Guide

## Issue Summary

Users report that:
1. Books don't persist between app restarts (must reimport every time)
2. An error occurs after importing a book

## Investigation Results

### What Was Tested

1. **Database and Storage Code**: Verified the implementation uses correct paths via `getApplicationDocumentsDirectory()` which persists across app restarts on Android/iOS.

2. **Integration Tests**: Created tests to verify database operations work correctly. However, integration tests run in isolated contexts and cannot test true persistence across app restarts.

3. **Import Flow**: Added error logging to capture what happens during import.

### Key Findings

- The persistence code is correctly implemented
- Database uses Drift/SQLite stored in app documents directory ✓
- EPUB files are saved to `documents/epubs/` subdirectory ✓
- Both locations should persist across app restarts

**However**: Integration tests cannot verify true persistence because each test gets fresh app data. Manual testing on the actual installed app is required.

## Manual Testing Procedure

### Step 1: Install the App

```bash
flutter install -d emulator-5554 --use-application-binary=build/app/outputs/flutter-apk/app-debug.apk
```

Or build and install:
```bash
flutter build apk --debug
adb -s emulator-5554 install -r build/app/outputs/flutter-apk/app-debug.apk
```

### Step 2: Launch the App and Import a Book

1. Open the app on the emulator
2. Tap "Import Book" button
3. Select an EPUB file from your device
4. Wait for import to complete
5. Verify the book appears in the library

### Step 3: Check Logcat for Errors

While importing, monitor logcat for errors:

```bash
adb -s emulator-5554 logcat | grep -i "rsvp\|flutter\|error\|exception"
```

Look for:
- "Import failed with error:" messages
- Stack traces
- Any Flutter exceptions

### Step 4: Close and Reopen the App

1. **Force close the app**: Swipe it away from recent apps (don't just press home)
2. **Relaunch the app**: Open it again from the app drawer
3. **Check the library**: Are your books still there?

### Step 5: Verify Data Exists on Device

Check if the database and EPUB files exist:

```bash
# Check database file
adb -s emulator-5554 shell "run-as com.rsvpreader.app ls -la /data/data/com.rsvpreader.app/app_flutter/"

# Check EPUB files
adb -s emulator-5554 shell "run-as com.rsvpreader.app ls -la /data/data/com.rsvpreader.app/app_flutter/epubs/"

# Query database (if sqlite3 is available)
adb -s emulator-5554 shell "run-as com.rsvpreader.app sqlite3 /data/data/com.rsvpreader.app/app_flutter/db.sqlite 'SELECT * FROM books;'"
```

## Expected Results

### If Persistence Works Correctly:
- Books appear in library after import
- Books remain in library after app restart
- Database file exists and contains book records
- EPUB files exist in the epubs directory

### If There's a Problem:
- Error message appears during or after import (check logcat)
- Books disappear after app restart
- Database or EPUB files don't exist
- Logcat shows exceptions or errors

## Debugging Steps

### If Import Fails:

1. Check logcat for the exact error message
2. Verify the EPUB file is valid and not corrupted
3. Check available storage space on device
4. Verify app has necessary permissions

### If Books Don't Persist:

1. Check if database file exists after import
2. Check if EPUB files exist after import
3. Look for errors in logcat when app restarts
4. Verify the app isn't being reinstalled/cleared between tests

### Common Issues:

1. **App Reinstallation**: If you reinstall the app, all data is cleared
2. **Clearing App Data**: Going to Settings > Apps > RSVP Reader > Storage > Clear Data will delete everything
3. **Multiple App Instances**: Make sure you're testing with the same installation
4. **File Permissions**: Ensure the app has write access to its data directory

## Next Steps for Diagnosis

To properly diagnose the issue, please provide:

1. **Logcat output** during import (use the command in Step 3)
2. **Screenshots** of any error messages
3. **Confirmation** that you're force-closing the app (not just pressing home)
4. **Output** from the verification commands in Step 5

With this information, we can identify the specific cause and fix it.

## Code Changes Made

Added error logging to help diagnose issues:

1. **Import Controller**: Now logs errors with stack traces when import fails
2. **Library Controller**: Now logs errors with stack traces when loading books fails

These logs will appear in logcat and help identify what's going wrong during import or library loading.
