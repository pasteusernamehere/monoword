# iOS Compatibility Checklist

This document outlines iOS-specific requirements and considerations for the RSVP Reader application.

## Build Requirements

### Minimum iOS Version
- **iOS 14.0+** required by `file_picker` package (uses PHPickerViewController)
- Update deployment target in Xcode project settings if needed

### Required Tools (macOS only)
- Xcode 14.0 or later
- CocoaPods (`pod install` must be run before building)
- Flutter SDK with iOS support enabled

## Info.plist Configuration

### Required Permissions
No special permissions required for basic EPUB reading functionality.

The app uses:
- Document picker (no permission needed - user-initiated)
- Local storage (sandboxed, no permission needed)

### Background Modes (Future Consideration)
If background audio or continuous playback is added in future:
```xml
<key>UIBackgroundModes</key>
<array>
    <string>audio</string>
</array>
```

## Storage and Sandbox

### App Document Directory
- Use `path_provider` package to get app documents directory
- Files stored in: `{AppDocumentsDirectory}/rsvp_reader/`
- No special entitlements required for app sandbox storage

### File Picker Integration
- Uses PHPickerViewController (iOS 14+) or UIDocumentPickerViewController
- Returns file bytes, not paths (iOS security model)
- Files must be copied to app-managed storage immediately after selection

## Safe Area Handling

### iPhone X and Later
- Use `SafeArea` widget to avoid notch and home indicator
- Reading interface should respect safe areas
- Test on various device sizes (iPhone SE to iPhone Pro Max)

### iPad Considerations
- Support multiple orientations (portrait and landscape)
- Consider split-screen multitasking
- Test on iPad Pro with different screen sizes

## Lifecycle Management

### App Suspension
- iOS aggressively suspends backgrounded apps
- Save reading progress frequently (every few words or on pause)
- Implement `ApplicationLifecycle` interface to handle state changes

### State Restoration
- Restore reading position when app returns from suspension
- Handle cold start (app terminated and relaunched)
- Test with actual device lifecycle events

## Code Signing and Distribution

### Development
- Automatic signing with Xcode managed certificates
- Physical device testing requires Apple Developer account (free tier OK)

### App Store Distribution
- Apple Developer Program membership ($99/year)
- App Store Connect configuration
- Provisioning profiles and certificates
- App Review guidelines compliance

## Testing Requirements

### Device Testing Checklist
- [ ] iPhone SE (small screen)
- [ ] iPhone 12/13/14 (standard size)
- [ ] iPhone Pro Max (large screen)
- [ ] iPad (tablet layout)
- [ ] Test on iOS 14.0 (minimum supported)
- [ ] Test on latest iOS version

### Lifecycle Testing
- [ ] Background app and resume
- [ ] Force quit and relaunch
- [ ] Low memory warning handling
- [ ] Incoming call interruption

### Storage Testing
- [ ] Import EPUB from Files app
- [ ] Import from iCloud Drive
- [ ] Verify file persists after app restart
- [ ] Test with large EPUB files (>50MB)

## Known Limitations

### Current Build Environment
- iOS builds cannot be performed on Linux development machines
- macOS required for iOS compilation and testing
- Consider cloud CI/CD (GitHub Actions, Bitrise) for automated iOS builds

### Plugin Compatibility
- `file_picker`: Verified iOS 14+ compatible
- `drift`: SQLite support verified for iOS
- `epub_pro`: Pure Dart, no platform-specific code
- All core dependencies are cross-platform compatible

## Future Considerations

### Widgets (iOS 14+)
- Could add home screen widget showing recent books
- Would require additional native code

### Apple Pencil Support
- Could enable annotation/highlighting with Apple Pencil
- Would require PencilKit integration

### Accessibility
- Test with VoiceOver screen reader
- Ensure Dynamic Type support
- Verify sufficient color contrast

## Resources

- [Flutter iOS Deployment](https://docs.flutter.dev/deployment/ios)
- [iOS Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines)
- [App Store Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
