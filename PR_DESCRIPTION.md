# MonoWord - RSVP Speed Reading App for Android & iOS

## Overview

MonoWord is a polished, offline-first RSVP (Rapid Serial Visual Presentation) speed reading application with EPUB support. Built with Flutter and Dart, targeting Android first with iOS as a first-class follow-on platform.

**Goal:** Build a distraction-free, privacy-focused speed reading experience that helps users read faster while maintaining comprehension.

## Key Features

### 📚 Book Management
- **EPUB Import:** Native document picker for EPUB files (EPUB 2 and 3)
- **Library View:** Grid display with book covers and metadata
- **Progress Tracking:** Automatic resume from last reading position
- **Bookmarks:** Create, list, and navigate bookmarks within books

### ⚡ RSVP Reading Engine
- **Word-by-Word Display:** One word at a time at a fixed focal point
- **ORP (Optimal Recognition Point):** Configurable focal position strategies for different languages
- **Drift-Free Timing:** Accurate presentation timing using absolute time calculations
- **Complexity-Aware Pacing:** Adaptive timing based on word length, syllables, and content type
- **Speed Control:** Adjustable WPM from 100 to 1000+ words per minute

### 🎨 Theme System
- **14 Reading Themes:** Solarized, Catppuccin, Nord, Gruvbox, Dracula, Tokyo Night, Rosé Pine, and more
- **Official Color Palettes:** MIT-licensed palettes optimized for reading comfort
- **WCAG AA Compliance:** 4.5:1 minimum contrast ratio, reduced blue light, low halation
- **Dark Mode Support:** Automatic dark mode for dark-only themes (Nord, Dracula, Tokyo Night)
- **Material Design 3:** Full M3 color system integration

### 📊 Reading Statistics
- **Session Tracking:** Time spent reading, words read, average WPM
- **Progress Dashboard:** Visual progress indicators and completion tracking
- **Historical Data:** Reading history and statistics over time

### ⚙️ Settings & Customization
- **Reading Preferences:** Font size, line spacing, word display options
- **Playback Controls:** Auto-play, loop chapter, skip silence options
- **Theme Selection:** Single unified dropdown with 14 alphabetically sorted themes
- **Persistence:** All settings saved locally and restored on app launch

### 🌍 Internationalization
- **Multilingual Support:** LanguageProfile system for language-specific behavior
- **ICU4X Integration:** Locale-aware formatting and text processing
- **12 Languages:** English, French, Spanish, German, Italian, Portuguese, Japanese, Chinese, Arabic, Hindi, Thai, and mixed-language support
- **Custom ORP Strategies:** Language-specific focal point calculations

### 📱 Platform Support
- **Android:** Full lifecycle handling with progress preservation
- **iOS:** Lifecycle handling with frequent auto-save
- **Responsive Layouts:** Optimized for phones and tablets
- **Accessibility:** Semantic labels, contrast compliance, touch target standards

### 🔒 Privacy-First Design
- **No Data Collection:** Zero personal information tracking
- **Offline-First:** No network dependency for normal operation
- **Local Storage Only:** All data stays on device
- **No Analytics:** No tracking, telemetry, or advertisements
- **No Account Required:** Use immediately without registration

## Technical Architecture

### Tech Stack
- **Framework:** Flutter 3.x (latest stable)
- **Language:** Dart SDK (compatible with Flutter version)
- **State Management:** Riverpod 2.x - compile-time safety, excellent testing support
- **Navigation:** GoRouter - officially maintained by Flutter team
- **Database:** Drift (formerly Moor) - type-safe SQLite wrapper with reactive queries
- **EPUB Parsing:** epub_pro 5.6.0 - actively maintained fork with lazy loading and CFI support
- **File Handling:** file_picker 13.x - native document picker integration

### Architecture Principles
- **Feature-Oriented Modular Design:** Clear separation between presentation, domain logic, data access, and platform integration
- **Platform-Independent Core:** RSVP engine, EPUB parsing, and business logic remain platform-agnostic
- **Platform Abstractions:** Platform-specific functionality isolated behind interfaces
- **Offline-First:** No network dependency for normal operation
- **Privacy-Focused:** No analytics, tracking, or telemetry

### Project Structure
```
lib/
├── app/                    # App configuration and routing
├── core/                   # Shared utilities and services
│   ├── services/          # EPUB parser, playback scheduler, ORP calculator
│   └── utils/             # Timing engine, word tokenizer
├── features/              # Feature-oriented modules
│   ├── library/           # Book library and import
│   ├── reader/            # RSVP reading interface
│   ├── bookmarks/         # Bookmark management
│   ├── statistics/        # Reading statistics
│   └── settings/          # User preferences
└── data/                  # Data layer (database, repositories)
```

## Development Workflow

### Code Quality Standards
- **Zero Analyzer Issues:** `flutter analyze` must report "No issues found!"
- **Comprehensive Testing:** 610+ unit and widget tests, all passing
- **Integration Tests:** Emulator-based UI automation tests
- **No Debug Prints:** Use `developer.log` or `debugPrint` in production code
- **Real Assertions:** Tests must verify actual behavior, not placeholders

### Testing Strategy
- **Unit Tests:** Business logic, timing engine, ORP calculations
- **Widget Tests:** UI components and interactions
- **Integration Tests:** End-to-end user flows on emulator
- **Performance Tests:** Memory usage and battery consumption optimization

### Documentation
- **Comprehensive README:** User guide and developer documentation
- **Inline Comments:** Complex logic documented with clear explanations
- **Knowledge Base:** All planning documents and technical specs in Crystalline

## Recent Achievements

### Theme System Completion
- ✅ Implemented 14 reading themes with official MIT-licensed palettes
- ✅ Replaced ALL hardcoded colors with theme-aware colors throughout app
- ✅ Fixed Library page theme compliance (AppBar, gear icon, FAB, background)
- ✅ Fixed Reader screen settings icon consistency
- ✅ Added comprehensive theme verification tests

### User Experience Improvements
- ✅ Table of Contents dialog UX improvements (removed confusing indexing)
- ✅ Responsive layouts for phones and tablets
- ✅ Accessibility features: semantic labels, contrast, touch targets
- ✅ Error handling with user feedback
- ✅ Battery consumption and resource usage optimization

### Bug Fixes
- ✅ Fixed book resume bug (progress now saves correctly)
- ✅ Fixed slider navigation bug (router persistence across rebuilds)
- ✅ Fixed reading progress not advancing past title page
- ✅ Fixed overlay stacking issue blocking back button and gear icon
- ✅ Resolved all analyzer errors (0 issues remaining)

### Code Cleanup
- ✅ Removed all debug print statements from tests and production code
- ✅ Removed unused imports and variables
- ✅ Cleaned up diagnostic test files
- ✅ Moved documentation to Crystalline knowledge base
- ✅ Removed non-code files from repository (.superpowers/, docs/, tool/)

## Performance Metrics

- **App Size:** Optimized for fast installation
- **Memory Usage:** Efficient EPUB parsing with lazy loading
- **Battery Consumption:** Minimized through drift-free scheduling
- **Startup Time:** Fast app launch with optimized initialization
- **Reading Performance:** Smooth 1000+ WPM presentation without stuttering

## Privacy & Security

- **No Data Collection:** Zero personal information tracking
- **Local Storage Only:** All data stays on device in app sandbox
- **No Network Requests:** Completely offline operation
- **No Third-Party SDKs:** No analytics or tracking services
- **Open Source:** MIT licensed, fully auditable codebase

## Getting Started

### For Users
1. Install MonoWord from your app store
2. Import EPUB books from your device
3. Start reading with RSVP technology
4. Customize themes and settings to your preference

### For Developers
1. Clone the repository
2. Run `flutter pub get` to install dependencies
3. Run `flutter analyze` to verify code quality
4. Run `flutter test` to execute all tests
5. Run `flutter run` to start the app on a connected device

## License

MIT License - Copyright (c) 2026 Scott Morton

See LICENSE file for full license text.

## Acknowledgments

- **Theme Palettes:** Official MIT-licensed palettes from Solarized, Catppuccin, Nord, Gruvbox, Dracula, Tokyo Night, and Rosé Pine projects
- **EPUB Parsing:** epub_pro project for robust EPUB support
- **Flutter Team:** For the excellent cross-platform framework
- **Open Source Community:** For inspiration and feedback

---

**Status:** Production Ready ✅  
**Tests:** 610+ passing ✅  
**Analyzer:** 0 issues ✅  
**Platform:** Android (iOS ready) ✅  
**Privacy:** 100% offline, no tracking ✅
