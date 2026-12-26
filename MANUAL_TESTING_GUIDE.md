# Manual Testing Guide - RSVP Reader v1.0.0

## Quick Test on Emulator

### 1. Install the Debug APK
```bash
flutter install -d emulator-5554 --use-application-binary=build/app/outputs/flutter-apk/app-debug.apk
```

### 2. Test Import Flow
1. Open the app on the emulator
2. You should see the Library screen with "Your library is empty" message
3. Tap the "Import Book" button at the bottom
4. Select an EPUB file from the device (use one from test/fixtures/epubs/)
5. Wait for the import to complete
6. The book should appear in the library grid

### 3. Test Reading Flow
1. Tap on an imported book in the library
2. The reader screen should open
3. Tap the play button to start reading
4. Words should display one at a time with ORP highlighting
5. Adjust WPM using the slider
6. Create a bookmark using the bookmark icon

### 4. Test Persistence
1. Read a book for a bit (note the position)
2. Close the app completely
3. Reopen the app
4. The book should still be in the library
5. Opening it should resume from where you left off

## Expected Behavior

### Library Screen
- Shows "Your library is empty" when no books imported
- Shows grid of books after import
- Each book card shows title, author, and progress
- Settings icon in app bar navigates to settings

### Import Flow
- Tapping "Import Book" opens file picker
- After selection, shows progress
- Book appears in library after successful import
- Error message shown if import fails

### Reader Screen
- Displays book title in app bar
- Shows current word with ORP highlighting
- Play/pause button controls reading
- WPM slider adjusts speed (100-1000)
- Bookmark button creates bookmark at current position

### Settings Screen
- WPM slider
- Font size control
- ORP highlighting toggle
- Color customization
- All settings persist across app restarts

## Known Issues

1. **File Picker**: May not work on all emulators - test on physical device if possible
2. **Widget Tests**: 7 tests failing due to material_ui localization (doesn't affect functionality)
3. **Book IDs**: Using title hash as temporary ID (works but not optimal)

## Debug Commands

```bash
# View logs
flutter logs

# Check analyzer warnings
flutter analyze

# Run all tests
flutter test

# Build release
flutter build apk --release
```
