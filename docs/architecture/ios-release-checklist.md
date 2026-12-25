# iOS Release Build Checklist

This document provides a comprehensive checklist for configuring and building the RSVP Reader iOS app for App Store submission.

**Note:** iOS development requires macOS with Xcode installed. These instructions assume you're working on a Mac.

## Prerequisites

- [ ] macOS (latest or previous major version)
- [ ] Xcode (latest stable version from Mac App Store)
- [ ] Apple Developer Account ($99/year) - required for App Store distribution
- [ ] Flutter SDK installed and up to date
- [ ] CocoaPods installed (`sudo gem install cocoapods`)

## Initial Setup

### 1. Open iOS Project in Xcode

```bash
cd ios
open Runner.xcworkspace
```

**Important:** Always open `.xcworkspace`, not `.xcodeproj`

### 2. Configure Signing & Capabilities

1. Select the **Runner** target in the project navigator
2. Go to **Signing & Capabilities** tab
3. Configure:
   - [ ] **Team**: Select your Apple Developer team
   - [ ] **Bundle Identifier**: Set to `com.rsvpreader.app` (or your preferred ID)
   - [ ] **Signing Certificate**: Select "Automatically manage signing"
   - [ ] **Provisioning Profile**: Should be created automatically

### 3. Configure Build Settings

In the **Build Settings** tab, search and configure:

#### General Settings
- [ ] **iOS Deployment Target**: Set to `14.0` or higher
- [ ] **Device Family**: Set to `1,2` (iPhone and iPad)
- [ ] **Targeted Device Families**: iPhone, iPad

#### Versioning
- [ ] **Current Project Version**: Matches pubspec.yaml version (e.g., `1.0.0`)
- [ ] **Bundle OS Type Code**: `APPL`
- [ ] **Product Bundle Identifier**: Matches bundle identifier above

#### Orientations
- [ ] **Supported interface orientations**: Configure as needed
  - Portrait (recommended for reading apps)
  - Portrait Upside Down
  - Landscape Left (optional)
  - Landscape Right (optional)

### 4. Configure App Icon

1. In Xcode, select **Assets.xcassets** in project navigator
2. Click on **AppIcon**
3. [ ] Add icon images for all required sizes:
   - iPhone: 60x60 @2x, 60x60 @3x
   - iPad: 76x76 @1x, 76x76 @2x, 83.5x83.5 @2x
   - iOS Marketing: 1024x1024

**Alternative:** Use Flutter's flutter_launcher_icons package to generate icons automatically

### 5. Configure Launch Screen

1. Open **LaunchScreen.storyboard** (if it exists)
2. [ ] Ensure launch screen works on all device sizes
3. [ ] Test on iPhone and iPad simulators

## Building for Release

### Option 1: Build via Command Line (No Code Signing)

```bash
flutter build ios --release --no-codesign
```

This creates a release build without code signing, useful for testing the build process.

### Option 2: Build via Xcode (With Code Signing)

1. In Xcode, select **Generic iOS Device** as the run destination
2. Select **Product** → **Archive** from the menu
3. Wait for archive to complete
4. In Organize window, click **Distribute App**
5. Follow the distribution wizard

### Option 3: Build and Run on Physical Device

1. Connect your iOS device via USB
2. Trust the computer on your device when prompted
3. In Xcode, select your device as the run destination
4. Select **Product** → **Run** (⌘R)
5. On first run, trust the developer certificate on device:
   - Settings → General → VPN & Device Management
   - Trust your developer certificate

## Pre-Submission Testing

### Functional Testing

- [ ] App launches successfully
- [ ] All features work correctly:
  - [ ] Import EPUB files
  - [ ] Read books with RSVP display
  - [ ] Adjust reading speed (WPM)
  - [ ] Navigate between chapters
  - [ ] Bookmark functionality
  - [ ] Settings persistence
  - [ ] Reading statistics
- [ ] No crashes or freezes
- [ ] Background/foreground transitions work correctly
- [ ] App handles iOS lifecycle events properly

### Performance Testing

- [ ] Smooth 60fps during word transitions
- [ ] No UI jank or stuttering
- [ ] Memory usage is reasonable (< 200MB for typical books)
- [ ] Large EPUB files (>20MB) load successfully
- [ ] Battery consumption is acceptable

### Visual Testing

- [ ] App icon displays correctly on home screen
- [ ] App name displays correctly
- [ ] All text is readable
- [ ] No layout issues on different screen sizes
- [ ] Dark mode works correctly (if supported)
- [ ] Landscape orientation works (if supported)

### Accessibility Testing

- [ ] VoiceOver works correctly
- [ ] Dynamic Type support (if implemented)
- [ ] Sufficient color contrast
- [ ] Touch targets are appropriately sized

## App Store Connect Setup

### 1. Create App Record

1. Go to [App Store Connect](https://appstoreconnect.apple.com/)
2. Click **My Apps** → **+** → **New App**
3. [ ] Fill in required information:
   - Platform: iOS
   - App Name: RSVP Reader (or your chosen name)
   - Primary Language: English
   - Bundle ID: Select from dropdown (must match Xcode configuration)
   - SKU: Unique identifier (e.g., `rsvp-reader-ios-001`)
   - User Access: Full Access

### 2. App Information

- [ ] **Category**: Books or Education
- [ ] **Content Rights**: Confirm you have rights to all content
- [ ] **Privacy Policy**: Required URL (even for offline apps)
- [ ] **Age Rating**: Complete questionnaire

### 3. Pricing and Availability

- [ ] **Price**: Free or set your price tier
- [ ] **Availability**: Select territories

### 4. App Store Listing

#### Screenshots Required

- [ ] **6.7" Display** (iPhone 14/15 Pro Max): 1290 x 2796 pixels
- [ ] **6.5" Display** (iPhone 11 Pro Max): 1242 x 2688 pixels
- [ ] **5.5" Display** (iPhone 8 Plus): 1242 x 2208 pixels
- [ ] **12.9" Display** (iPad Pro 6th gen): 2048 x 2732 pixels

**Screenshot Tips:**
- Show the app in use (reading screen, library, settings)
- Highlight key features
- Use device frames for professional appearance
- Ensure text is readable at thumbnail size

#### App Description

- [ ] **Description**: Compelling description of your app
- [ ] **Keywords**: Up to 100 characters, comma-separated
- [ ] **Promotional Text**: Optional, up to 170 characters
- [ ] **What's New**: Describe updates for this version

#### App Preview (Optional)

- [ ] Video preview (15-30 seconds) showing app in use
- [ ] Maximum 3 previews per device size

### 5. Build Configuration

1. In your app record, go to **Build** section
2. [ ] Upload build via Xcode or Transporter app
3. [ ] Wait for processing (can take 10-30 minutes)
4. [ ] Select build for submission

### 6. Version Information

- [ ] **Version String**: Matches CFBundleShortVersionString (e.g., "1.0.0")
- [ ] **Build Number**: Unique build number (incremented for each upload)
- [ ] **What's New**: Describe changes in this version
- [ ] **Promotional Text**: Optional marketing text

## App Review Guidelines Compliance

### Common Rejection Reasons to Avoid

- [ ] **Crashes**: App must not crash or show errors
- [ ] **Placeholder Content**: No "lorem ipsum" or incomplete features
- [ ] **Bugs**: Fix any noticeable bugs before submission
- [ ] **Incomplete Information**: All metadata must be complete
- [ ] **Duplicate Versions**: Don't submit identical apps
- [ ] **Spam**: Don't manipulate the App Store

### Privacy Requirements

- [ ] **Privacy Policy URL**: Required, even for offline apps
- [ ] **App Privacy Details**: Complete data collection questionnaire
- [ ] **Permission Usage**: Explain why each permission is needed

### Design Guidelines

- [ ] Follow iOS Human Interface Guidelines
- [ ] Use standard iOS controls and patterns
- [ ] Support Dark Mode (if applicable)
- [ ] Respect user preferences

## Submission Process

### 1. Submit for Review

1. In App Store Connect, go to your app version
2. [ ] Complete all required sections (shown in red)
3. [ ] Answer export compliance questions
4. [ ] Add advertising identifier usage (if applicable)
5. [ ] Click **Submit for Review**

### 2. Review Timeline

- **Typical Review Time**: 24-48 hours (can vary)
- **Expedited Review**: Available for critical bugs (limited availability)
- **Status Updates**: Monitor in App Store Connect

### 3. After Approval

- [ ] **Manual Release**: You control when app goes live
- [ ] **Automatic Release**: App goes live immediately after approval
- [ ] **Phased Release**: Gradual rollout to catch issues early

## Post-Launch

### Monitoring

- [ ] Monitor crash reports in Xcode Organizer
- [ ] Check App Store Connect for user reviews
- [ ] Monitor analytics (if implemented)
- [ ] Respond to user reviews and feedback

### Updates

- [ ] Plan regular updates to fix bugs and add features
- [ ] Test updates thoroughly before submission
- [ ] Use semantic versioning (e.g., 1.0.0, 1.0.1, 1.1.0)
- [ ] Write clear "What's New" descriptions

## Troubleshooting

### Common Issues

#### "No profiles for 'com.rsvpreader.app' were found"
- **Solution**: Ensure bundle identifier matches in Xcode and App Store Connect

#### "Signing for 'Runner' requires a development team"
- **Solution**: Select your team in Signing & Capabilities

#### "Provisioning profile doesn't include..."
- **Solution**: Enable "Automatically manage signing" in Xcode

#### Build fails with CocoaPods errors
```bash
cd ios
pod repo update
pod install --repo-update
```

#### App crashes on launch
- **Check**: Console logs in Xcode
- **Verify**: All permissions are properly configured
- **Test**: On physical device, not just simulator

## Resources

- [App Store Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- [Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines)
- [App Store Connect Help](https://help.apple.com/app-store-connect/)
- [Flutter iOS Deployment](https://docs.flutter.dev/deployment/ios)
- [Xcode Release Notes](https://developer.apple.com/xcode/releasenotes/)

## Checklist Summary

Before submitting to App Store, ensure:

- [ ] All tests pass on physical iOS devices
- [ ] App icon and launch screen configured
- [ ] Bundle identifier set correctly
- [ ] Signing configured with your developer account
- [ ] Screenshots prepared for all required sizes
- [ ] App metadata complete in App Store Connect
- [ ] Privacy policy URL available
- [ ] Build uploaded and processed
- [ ] All App Store Connect sections completed
- [ ] Ready to submit for review

---

**Last Updated:** 2026-12-25  
**Flutter Version:** 3.x  
**iOS Deployment Target:** 14.0+
