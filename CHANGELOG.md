# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-12-25

Initial Release

### Added
- **EPUB Import**: Import EPUB files from device storage with progress tracking
- **RSVP Reading Engine**: Rapid Serial Visual Presentation with ORP (Optimal Recognition Point) highlighting
- **Library Management**: View and manage imported books with reading progress
- **Reading Progress Persistence**: Automatic saving and restoration of reading position
- **Bookmarks**: Create and manage bookmarks at any position in a book
- **User Settings**: Customize WPM, font size, ORP highlighting, and more
- **Database Backend**: Persistent SQLite database via Drift for all user data
- **Lazy Loading**: Efficient memory usage for large EPUB files (50MB+)
- **Cross-Platform Support**: Android (primary) and iOS support
- **Comprehensive Testing**: 210+ unit, widget, integration, and performance tests
- **Accessibility**: Screen Reader support and semantic labels

### Technical Features
- Feature-oriented modular architecture
- Riverpod state management
- Drift (SQLite) database with code generation
- epub_pro for EPUB parsing
- go_router for navigation
- Material UI components

### Performance
- Lazy loading of chapter content reduces memory usage
- Efficient word tokenization (< 100ms for 10k words)
- Smooth 60fps reading experience
- Memory usage optimized for large files

### Privacy & Security
- All data stored locally (no cloud dependencies)
- No network permissions required
- Offline-first design
- No data collection - we do not collect any user data
- Privacy focused by design

## [Unreleased]

### Planned Features
- Reading statistics and analytics dashboard
- Text-to-speech integration
- Custom fonts and themes
- Sync across devices (optional, privacy-focused)
- Export reading data

---

[1.0.0]: https://github.com/yourusername/rsvp-reader/releases/tag/v1.0.0
