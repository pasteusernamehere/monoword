<img src="assets/images/app_icon_light.png" width="96" alt="MonoWord icon: an infinity symbol above an open book">

# MonoWord

**Read EPUB books one word at a time.** Free, offline and without ads.

MonoWord shows a book as single words in the middle of the screen, at the speed
you choose. This is called rapid serial visual presentation (RSVP): your eyes
rest while the words come to you.

## Features

**Reading**
- 100 to 1000 words per minute
- Longer pauses at punctuation and paragraphs, adjustable for each kind
- Long words and numbers stay a little longer
- Move by sentences or chapters, or open the table of contents
- Bookmarks, and your position is always kept

**Books**
- EPUB 2 and 3, from your files or shared from another app
- A library with covers and progress
- Splits Chinese, Japanese and Thai into words; shows Arabic from right to left

**Appearance**
- 14 themes: System, Light, Dark, Catppuccin Latte and Mocha, Dracula, Gruvbox
  Light and Dark, Nord, Rosé Pine and Rosé Pine Dawn, Solarized Light and Dark,
  Tokyo Night
- Four font families, from 12 to 48 pt
- Portrait, landscape or as the device is held

**Languages**
- English, French, German and Spanish, following your device
- Books can be in a different language from the app

**Privacy**
- No accounts, analytics or ads
- The Android app has no internet permission

See the [user guide](docs/USER_GUIDE.md) for how it works.

## Platforms

| Platform | State |
|---|---|
| Android 7.0 and later | Supported and tested |
| iOS 15 and later | Project included, not yet tested on a device |
| macOS, Windows, Linux, web | Project files only, not supported |

## Build

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.50.4 or later
and the Android SDK.

```bash
git clone https://github.com/pasteusernamehere/monoword.git
cd monoword
flutter pub get
flutter run                    # on a connected device or emulator
flutter build apk --release
```

A release is signed with the key named in `android/key.properties`. Without that
file the debug key is used, which is fine for your own device but not for
publishing. [Releasing for Android](docs/RELEASING.md) has the steps.

## Test

```bash
flutter analyze
flutter test

# On a device or emulator
flutter test integration_test/app_test.dart -d <device>
flutter test integration_test/device_test.dart -d <device>
```

The same user flows run as quick widget tests and on a device.
[AGENTS.md](AGENTS.md) explains what belongs where.

## Documentation

- [User guide](docs/USER_GUIDE.md)
- [Privacy policy](docs/PRIVACY_POLICY.md)
- [Architecture](docs/architecture.md)
- [Releasing for Android](docs/RELEASING.md)
- [Changelog](CHANGELOG.md)
- [Brand artwork](assets/branding/README.md)
- [Google Play listing](store/google-play/listing.md)
- [Development rules](AGENTS.md)

## Contribute

Report bugs and suggest features in the
[issues](https://github.com/pasteusernamehere/monoword/issues). Before you open a
pull request, read [AGENTS.md](AGENTS.md): it covers branch names, commit
messages, and the checks that have to pass.

## License

[MIT](LICENSE), Copyright (c) 2026 Scott Morton.

MonoWord builds on [epub_pro](https://pub.dev/packages/epub_pro),
[Riverpod](https://riverpod.dev/), [go_router](https://pub.dev/packages/go_router),
[Drift](https://drift.simonbinder.eu/) and [ICU4X](https://github.com/unicode-org/icu4x).
The palettes come from [Catppuccin](https://catppuccin.com/),
[Dracula](https://draculatheme.com/), [Gruvbox](https://github.com/morhetz/gruvbox),
[Nord](https://www.nordtheme.com/), [Rosé Pine](https://rosepinetheme.com/),
[Solarized](https://ethanschoonover.com/solarized/) and
[Tokyo Night](https://github.com/folke/tokyonight.nvim). The app lists all licences
under **Settings > About MonoWord**.
