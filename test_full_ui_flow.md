# Full UI Test - RSVP Reader

## Test Steps

### 1. Launch App
- Open app from emulator
- Should see Library screen with "Your library is empty" message

### 2. Import a Book
- Tap "Import Book" button
- Select an EPUB file (use test fixture if needed)
- Wait for import to complete
- Book should appear in library grid

### 3. Open a Book
- Tap on the imported book card
- **Should navigate to Reader screen** (this was broken, now fixed)
- Reader should show book title in app bar
- Should see play/pause controls

### 4. Test Reading
- Tap play button
- Words should display one at a time
- Adjust WPM slider if needed
- Create a bookmark

### 5. Test Navigation
- Press back button
- Should return to Library
- Book should still be in library

## What Was Fixed

**Bug:** Tapping a book showed "Opening [title]" snackbar instead of navigating to reader

**Fix:** Changed from:
```dart
ScaffoldMessenger.of(context)
    .showSnackBar(SnackBar(content: Text('Opening ${book.title}')));
```

To:
```dart
context.go('/reader/${book.id}');
```

## Expected Behavior Now

1. ✅ App launches without errors
2. ✅ Library screen displays
3. ✅ Import button works
4. ✅ Books appear in library after import
5. ✅ **Tapping a book navigates to Reader** (FIXED)
6. ⏳ Reader screen loads and displays content
7. ⏳ Play/pause controls work
8. ⏳ Bookmarks can be created
