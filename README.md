# MonoWord

**Stress-free, ad-free speed reading for your EPUB library**

MonoWord (RSVP Reader) is a privacy-first Flutter application that transforms your EPUB books into a rapid serial visual presentation (RSVP) experience. Read faster, focus better, and enjoy your books without distractions, ads, or tracking.

## 🎯 Why MonoWord?

- **100% Free & Open Source** - No hidden costs, no premium tiers
- **Completely Ad-Free** - Never see an advertisement, ever
- **Privacy Focused** - All data stored locally, zero tracking, zero analytics
- **Offline First** - Works completely offline, no internet required after import
- **Stress-Free Reading** - Clean, distraction-free interface designed for focus

## ✨ Features

### 🚀 RSVP Reading
- **Rapid Serial Visual Presentation** - Words flash one at a time at your chosen speed
- **Adjustable WPM** - Control reading speed from 100 to 1000+ words per minute
- **ORP Highlighting** - Optional optimal recognition point highlighting for faster reading
- **Pause Controls** - Automatic pauses at punctuation (commas, periods, paragraphs)
- **Word Navigation** - Skip forward/backward, restart chapters

### 📚 EPUB Support
- **Import EPUB Files** - Load books directly from your device
- **Automatic Parsing** - Extracts title, author, chapters, and cover images
- **Chapter Navigation** - Jump to any chapter instantly
- **Cover Art Display** - Beautiful library view with book covers

### 🔖 Bookmarks & Progress
- **Save Your Place** - Automatic progress tracking across sessions
- **Bookmark Positions** - Save specific locations for quick access
- **Resume Reading** - Pick up exactly where you left off
- **Reading Statistics** - Track words read, time spent, and average speed

### 🎨 Beautiful Themes
- **14 Theme Options** - Including popular open-source palettes:
  - Catppuccin (Latte & Mocha)
  - Dracula
  - Gruvbox (Light & Dark)
  - Nord
  - Rosé Pine (Dawn & Main)
  - Solarized (Light & Dark)
  - Tokyo Night
  - System, Light, and Dark modes
- **Full Theme Compliance** - Every UI element respects your chosen theme
- **Reading-Optimized** - WCAG AA contrast standards for comfortable reading

### ⚙️ Customization
- **Font Size Control** - Adjust text size from 12pt to 48pt
- **Font Family Selection** - Choose from system fonts
- **Screen Orientation** - Support for all device orientations
- **Keep Screen Awake** - Optional screen timeout prevention during reading

### 🔒 Privacy & Security
- **No Analytics** - We don't track how you use the app
- **No Ads** - Zero advertisements, ever
- **Local Storage** - All books and progress stored on your device
- **No Network Required** - Works completely offline after import
- **Open Source** - Audit the code yourself

### 📴 Offline First
- **Works Completely Offline** - No internet required after import
- **Local Data Storage** - All books and progress on your device
- **No Cloud Sync** - Your data stays on your device

## 📱 Platform Support

- **Android** - Full support with all orientations
- **iOS** - Native iOS support (coming soon)

## 🚀 Getting Started

### Installation

1. **Download the APK** from releases or build from source
2. **Install on your device** (enable "Install from unknown sources" if needed)
3. **Open MonoWord** and start importing books!

### Building from Source

```bash
# Clone the repository
git clone https://github.com/pasteusernamehere/MonoWord.git
cd MonoWord

# Install dependencies
flutter pub get

# Run on connected device/emulator
flutter run

# Build release APK
flutter build apk --release
```

### First Steps

1. **Import a Book** - Tap the "Import Book" button and select an EPUB file
2. **Start Reading** - Tap any book to open it
3. **Adjust Speed** - Use the WPM slider to find your comfortable reading speed
4. **Enjoy** - Let MonoWord handle the rest!

## 🎨 Theme Selection

MonoWord includes 14 carefully crafted themes optimized for reading comfort:

- **Catppuccin Latte/Mocha** - Modern, warm color palettes
- **Dracula** - Classic dark theme with purple accents
- **Gruvbox** - Retro groove colors (light and dark variants)
- **Nord** - Arctic, bluish-gray theme
- **Rosé Pine** - Soothing, pastel-inspired themes
- **Solarized** - Precision-designed color scheme (light and dark)
- **Tokyo Night** - Dark theme with neon accents

All themes are alphabetically sorted in the settings for easy browsing.

## 🔒 Privacy & Security

- **No Analytics** - We don't track how you use the app
- **No Ads** - Zero advertisements, ever
- **Local Storage** - All books and progress stored on your device
- **No Network Required** - Works completely offline after import
- **Open Source** - Audit the code yourself

## 🧪 Testing

MonoWord has comprehensive test coverage:

```bash
# Run all unit and widget tests
flutter test

# Run integration tests on emulator
flutter test integration_test/theme_compliance_test.dart -d emulator-5554
```

**Test Coverage:**
- 600+ unit and widget tests
- Comprehensive integration tests
- Theme compliance validation
- EPUB parsing verification
- Database persistence testing

## 🛠️ Development

### Requirements

- Flutter 3.50.4 or higher
- Dart 3.14.4 or higher
- Android SDK (for Android builds)
- iOS SDK (for iOS builds, coming soon)

### Code Quality

```bash
# Run analyzer (must show "No issues found!")
flutter analyze

# Run all tests
flutter test
```

### Project Structure

```
lib/
├── app/                    # App configuration (router, theme)
├── core/                   # Core utilities (database, models, services)
└── features/               # Feature modules
    ├── bookmarks/          # Bookmark management
    ├── epub_import/        # EPUB parsing and import
    ├── library/            # Library screen and book cards
    ├── reader/             # RSVP reader and playback controls
    ├── reading_statistics/ # Reading stats and analytics
    └── settings/           # User preferences and themes
```

## 📖 Documentation

- [User Guide](docs/USER_GUIDE.md) - Complete user documentation
- [Privacy Policy](docs/PRIVACY_POLICY.md) - How we protect your privacy
- [CHANGELOG](CHANGELOG.md) - Version history and changes
- [AGENTS.md](AGENTS.md) - Development guidelines and standards
- [Architecture Docs](docs/architecture/) - Technical architecture details

## 🤝 Contributing

Contributions are welcome! Please:

1. Fork the repository
2. Create a feature branch
3. Make your changes with tests
4. Ensure `flutter analyze` shows no issues
5. Ensure all tests pass
6. Submit a pull request

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

**Copyright (c) 2026 Scott Morton**

## 🙏 Acknowledgments

- **EPUB Parsing** - Powered by [epub_pro](https://pub.dev/packages/epub_pro)
- **State Management** - [Riverpod](https://riverpod.dev/)
- **Routing** - [go_router](https://pub.dev/packages/go_router)
- **Database** - [Drift](https://drift.simonbinder.eu/)
- **Theme Palettes** - Official MIT-licensed palettes from:
  - [Catppuccin](https://catppuccin.com/)
  - [Dracula Theme](https://draculatheme.com/)
  - [Gruvbox](https://github.com/morhetz/gruvbox)
  - [Nord Theme](https://www.nordtheme.com/)
  - [Rosé Pine](https://rosepinetheme.com/)
  - [Solarized](https://ethanschoonover.com/solarized/)
  - [Tokyo Night](https://github.com/folke/tokyonight.nvim)

## 💬 Support

- **Issues** - Report bugs on [GitHub Issues](https://github.com/pasteusernamehere/MonoWord/issues)
- **Discussions** - Join conversations in [GitHub Discussions](https://github.com/pasteusernamehere/MonoWord/discussions)

## 🗺️ Roadmap

- [ ] iOS support
- [ ] PDF support
- [ ] Text-to-speech integration
- [ ] Custom font uploads
- [ ] Reading goals and streaks
- [ ] Export reading statistics
- [ ] Dictionary integration
- [ ] Multi-language support

---

**Read faster. Focus better. Enjoy your books.** 📚✨

*MonoWord - Stress-free, ad-free speed reading*