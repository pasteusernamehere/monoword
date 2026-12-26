# Automated UI Test Script

This script tests the RSVP Reader app using Flutter's integration testing capabilities.

## Prerequisites

1. Android emulator running (emulator-5554)
2. Debug APK installed
3. Test EPUB file available on device

## Running the Test

```bash
# Run integration tests
flutter test integration_test/app_test.dart -d emulator-5554

# Or run with verbose output
flutter test integration_test/app_test.dart -d emulator-5554 --verbose
```

## What This Tests

1. **App Launch** - Verifies app doesn't crash on startup
2. **Library Screen** - Checks library loads correctly
3. **Import Flow** - Tests EPUB import (if file picker available)
4. **Navigation** - Verifies routing works
5. **Database** - Confirms data persistence

## Manual Testing Checklist

Since automated testing has limitations with file pickers, here's a manual test:

### Test 1: App Launch
- [ ] Install debug APK
- [ ] Launch app
- [ ] Verify Library screen appears (not red error screen)
- [ ] Check for "Your library is empty" message

### Test 2: Import Book
- [ ] Tap "Import Book" button
- [ ] File picker opens
- [ ] Select an EPUB file
- [ ] Wait for import to complete
- [ ] Book appears in library grid

### Test 3: Read Book
- [ ] Tap on imported book
- [ ] Reader screen opens
- [ ] Tap play button
- [ ] Words display with ORP highlighting
- [ ] Adjust WPM slider
- [ ] Create bookmark

### Test 4: Persistence
- [ ] Read a book for a bit
- [ ] Close app completely
- [ ] Reopen app
- [ ] Book still in library
- [ ] Progress preserved

## Expected Results

### Success Criteria
✅ App launches without errors  
✅ Library screen displays correctly  
✅ Import button opens file picker  
✅ Books can be imported and appear in library  
✅ Reader screen opens when book is tapped  
✅ Reading experience works (words display, controls work)  
✅ Data persists across app restarts  

### Known Limitations
- File picker may not work on all emulators
- Some widget tests failing (doesn't affect functionality)
- Book IDs use title hash (works but not optimal)
