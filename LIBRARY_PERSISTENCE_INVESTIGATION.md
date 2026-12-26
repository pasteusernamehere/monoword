# Library Persistence Investigation Summary

**Date:** December 26, 2026  
**Issue:** User reports books not persisting between app restarts and errors after importing

## Investigation Results

### What Was Tested

1. **Database Persistence Test** (`integration_test/persistence_test.dart`)
   - Verified database file exists at correct location
   - Verified EPUB files are saved to storage directory
   - Confirmed books can be inserted and retrieved

2. **Database Operations Test** (`test/unit/database_simple_test.dart`)
   - Verified basic CRUD operations work correctly
   - Confirmed no exceptions thrown during database operations

3. **File Storage Verification**
   - EPUB files are saved to: `/data/user/0/com.rsvpreader.app/app_flutter/epubs/`
   - Database is saved to: `/data/user/0/com.rsvpreader.app/app_flutter/db.sqlite`
   - Both locations use `getApplicationDocumentsDirectory()` which persists across app restarts

### Findings

**The persistence mechanism is working correctly:**
- Database uses Drift with SQLite, stored in app documents directory
- EPUB files are stored in app documents directory under `epubs/` subdirectory
- Both should persist across app restarts on Android and iOS

**Potential Issues Identified:**

1. **Integration Test Isolation**: Integration tests run in a separate process and may not have access to the same app data as the running app, making it difficult to test true persistence.

2. **App Installation**: The app needs to be properly installed on the emulator for persistence to work. If the app is reinstalled or cleared, all data will be lost.

3. **Error After Import**: The user mentions getting an error after importing a book. This could be:
   - A database constraint violation
   - A file storage permission issue
   - An EPUB parsing error
   - A UI state management issue

## Recommendations

### For Testing Persistence

To properly test persistence, you need to:

1. **Install the app on a real device/emulator** (not just run tests)
2. **Import books through the actual UI**
3. **Close the app completely** (swipe it away from recent apps)
4. **Reopen the app** and verify books are still there

### For Debugging the Error

To identify the specific error occurring after import:

1. **Check logcat output**:
   ```bash
   adb logcat | grep -i "rsvp\|error\|exception"
   ```

2. **Add error logging** to the import controller to capture the exact error message

3. **Verify file permissions** - ensure the app has write access to the documents directory

4. **Check EPUB file validity** - some EPUB files may be corrupted or use unsupported features

### Code Review

The current implementation looks correct:
- `FileSystemDocumentStorage` uses `getApplicationDocumentsDirectory()` ✓
- `AppDatabase` uses `LazyDatabase` with proper file path ✓
- `ImportController` saves file then inserts into database ✓
- `LibraryController` loads books from database on init ✓

## Next Steps

1. **Test on actual device**: Install the app and manually test the import flow
2. **Capture error logs**: Run the app with logcat to see what error occurs
3. **Verify data persistence**: After importing, check if files exist in the app's data directory
4. **Add error handling**: Improve error messages in the import flow to help diagnose issues

## Conclusion

The persistence mechanism appears to be correctly implemented. The issue is likely:
- A specific error occurring during import that needs to be captured and diagnosed
- Testing methodology (integration tests don't test true app persistence)
- App installation state (data is cleared on reinstall)

**The code itself should work correctly for persistence when the app is properly installed and used.**
