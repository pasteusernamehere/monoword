# Changelog

All notable changes to RSVP Reader will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Planned Features
- Cloud sync option (optional, privacy-respecting)
- Multiple device support
- Reading themes and customization packs
- Integration with external EPUB libraries
- Advanced statistics and insights
- Export reading data

## [1.0.0] - 2026-12-25

### Added - Initial Release

#### Core Features
- **EPUB Import**: Import EPUB files from device storage
- **RSVP Reading**: Rapid Serial Visual Presentation with One Piece Reading (ORP) display
- **Library Management**: View and organize imported books
- **Reading Progress**: Automatic position tracking and restoration
- **Bookmarks**: Save and navigate to specific positions in books

#### Reading Experience
- **Adjustable Speed**: 100-1000 words per minute (WPM)
- **Pause Customization**: Configure pauses at punctuation marks
  - Comma, period, question mark, exclamation mark
  - Semicolon and colon pauses
  - Paragraph break pauses
- **Playback Controls**: Play, pause, skip forward/backward
- **Chapter Navigation**: Move between chapters easily
- **Auto-resume**: Continue reading from last position

#### Customization
- **Font Settings**: Adjustable font size (12-48pt) and font family
- **Theme Support**: Light, dark, and system theme modes
- **Color Customization**: Background and text color options
- **ORP Highlighting**: Toggle pivot character highlighting
- **Screen Orientation**: Portrait, landscape, or system default

#### User Experience
- **Offline First**: Complete functionality without internet connection
- **Privacy Focused**: No data collection, tracking, or analytics
- **No Ads**: Completely free with no advertisements
- **No Accounts**: No registration or login required
- **Responsive Design**: Adapts to phone and tablet screen sizes

#### Statistics & Insights
- **Reading Time Tracking**: Total time spent reading
- **Speed Metrics**: Average WPM and reading sessions
- **Progress Tracking**: Books completed and in progress
- **Session History**: Recent reading sessions with details

#### Accessibility
- **Screen Reader Support**: Full compatibility with TalkBack (Android) and VoiceOver (iOS)
- **Semantic Labels**: All interactive elements properly labeled
- **Touch Targets**: Minimum 48x48dp for easy interaction
- **Reduced Motion**: Respects system animation preferences
- **High Contrast**: Meets WCAG AA contrast standards

#### Platform Support
- **Android**: Full support for Android 5.0+ (API 21+)
- **iOS**: Optimized for iOS 14.0+
- **Cross-Platform**: Consistent experience across devices
- **Lifecycle Handling**: Proper state preservation on background/foreground

#### Performance
- **Efficient Parsing**: Fast EPUB parsing with epub_pro library
- **Lazy Loading**: On-demand chapter loading for large books
- **Memory Optimization**: Handles books up to 50MB+ efficiently
- **Battery Optimized**: Minimal battery drain during reading sessions
- **Smooth Animations**: 60fps word transitions

#### Technical Features
- **Modern Architecture**: Feature-oriented modular design
- **State Management**: Riverpod for reactive state management
- **Local Database**: Drift (SQLite) for reliable data persistence
- **File Handling**: Secure local storage with proper permissions
- **Error Handling**: Comprehensive error handling with user-friendly messages

#### Documentation
- **User Guide**: Complete guide for using the app
- **Privacy Policy**: Clear privacy commitments
- **Architecture Docs**: Technical documentation for developers
- **Release Checklists**: Build and deployment guides

### Security
- No network permissions required
- All data stored locally in app sandbox
- Secure file handling with proper permissions
- No third-party tracking or analytics

### Privacy
- Zero data collection
- No account required
- No telemetry or analytics
- Complete offline operation
- Open source commitment

---

## Version History Summary

### v1.0.0 (2026-12-25)
Initial release with complete feature set:
- EPUB import and reading
- RSVP/ORP display technology
- Customizable reading experience
- Bookmarks and progress tracking
- Reading statistics
- Accessibility features
- Cross-platform support (Android & iOS)
- Privacy-first design

---

## Upgrade Notes

### From Pre-release Versions
- No migration needed for v1.0.0 (first stable release)
- All features are new in this version

### Future Upgrades
- Database migrations will be automatic
- User preferences will be preserved
- Book library will remain intact
- Settings will carry forward

---

## Deprecation Policy

RSVP Reader follows semantic versioning:
- **Major** (X.0.0): Breaking changes, significant new features
- **Minor** (1.X.0): New features, backward compatible
- **Patch** (1.0.X): Bug fixes, security patches

Deprecated features will be announced at least one minor version before removal.

---

## Support

For issues, questions, or feature requests:
- Open an issue on GitHub
- Check existing issues for solutions
- Review the [User Guide](docs/USER_GUIDE.md)

---

**Thank you for using RSVP Reader!** 🎉
