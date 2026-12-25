# RSVP Reader

A modern, offline-first speed reading application for EPUB books using Rapid Serial Visual Presentation (RSVP) technology.

## Features

- **EPUB Support**: Import and read EPUB books from your device
- **RSVP Reading**: Read at high speeds (100-1000 WPM) with One Piece Reading (ORP) display
- **Offline First**: All data stored locally, no internet required
- **Privacy Focused**: No analytics, tracking, or account requirements
- **Cross Platform**: Works on Android and iOS devices
- **Customizable**: Adjust reading speed, font size, colors, and more
- **Bookmarks**: Save your place and return later
- **Reading Statistics**: Track your reading progress and speed
- **Accessibility**: Screen reader support and accessibility features

## Screenshots

*Coming soon*

## Installation

### From Source

1. Clone the repository:
```bash
git clone https://github.com/yourusername/rsvp-reader.git
cd rsvp-reader
```

2. Install dependencies:
```bash
flutter pub get
```

3. Run the app:
```bash
flutter run
```

### Building Release

#### Android

1. Configure signing (see `android/key.properties.template`)
2. Build APK:
```bash
flutter build apk --release
```

3. Or build App Bundle for Play Store:
```bash
flutter build appbundle --release
```

#### iOS

See [iOS Release Checklist](docs/architecture/ios-release-checklist.md) for complete instructions.

## Development

### Prerequisites

- Flutter SDK 3.x or higher
- Dart SDK (included with Flutter)
- Android Studio or Xcode (for platform-specific development)

### Project Structure

```
lib/
├── core/                 # Core functionality and utilities
│   ├── models/          # Data models
│   ├── services/        # Business logic services
│   ├── storage/         # Database and file storage
│   └── utilities/       # Helper utilities
├── features/            # Feature modules
│   ├── epub_import/     # EPUB parsing and import
│   ├── library/         # Book library management
│   ├── reader/          # RSVP reading interface
│   ├── settings/        # User preferences
│   ├── bookmarks/       # Bookmark management
│   └── reading_statistics/  # Reading analytics
└── main.dart           # Application entry point
```

### Running Tests

```bash
# Run all tests
flutter test

# Run specific test file
flutter test test/unit/word_tokenizer_test.dart

# Run with coverage
flutter test --coverage
```

### Architecture

The app follows a feature-oriented modular architecture:

- **Presentation Layer**: UI widgets and screens
- **Application Layer**: State management with Riverpod
- **Domain Layer**: Business logic and services
- **Data Layer**: Storage and persistence

See [Architecture Documentation](docs/architecture/) for more details.

## Technology Stack

- **Framework**: Flutter 3.x
- **State Management**: Riverpod 2.x
- **Navigation**: GoRouter
- **Database**: Drift (SQLite)
- **EPUB Parsing**: epub_pro
- **File Picking**: file_picker

## Documentation

- [User Guide](docs/USER_GUIDE.md) - How to use the app
- [Privacy Policy](docs/PRIVACY_POLICY.md) - Data handling and privacy
- [Changelog](CHANGELOG.md) - Version history
- [Architecture Docs](docs/architecture/) - Technical documentation

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add some amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For issues and questions:
- Open an issue on GitHub
- Check existing issues for solutions
- Read the [User Guide](docs/USER_GUIDE.md)

## Acknowledgments

- Built with [Flutter](https://flutter.dev)
- EPUB parsing powered by [epub_pro](https://pub.dev/packages/epub_pro)
- Inspired by speed reading techniques and RSVP technology

---

**Note**: This is a free, open-source application with no ads, subscriptions, or in-app purchases.
