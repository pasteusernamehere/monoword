# Changelog

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and
versions follow [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [1.1.0] - 2027-01-01

### Added

- The app is available in French, German and Spanish as well as English. It
  follows the language of the device, or the one chosen for it in the settings of
  Android 13 and later or iOS.
- A file that is already in the library is not imported again.

### Changed

- While paused, the reader shows the progress in the chapter and the book in large
  figures with bars, and the time left in the chapter. It uses the whole space
  above the playback buttons, which are now at the bottom of the screen.
- The buttons beside Play move by sentence instead of by three words: back to the
  start of the sentence, then to the one before, or forward to the next.
- The contents open at the current chapter instead of at the top.
- A cover picture is no longer listed in the contents or counted as a chapter, and
  file names are no longer shown as chapter titles.
- Dates, times, decimals and percentages are written as is usual in the user's
  language and country. American dates have the month first.
- Messages about failed imports and unreadable books say what to do instead of
  showing technical details.

## [1.0.0] - 2026-12-31

The first release: reading EPUB books one word at a time, a library with covers,
bookmarks, 14 themes, and importing by sharing. The changes below are since the
earlier development builds.

### Breaking

- The app ID is now `com.infinitylab.monoword`. Devices treat this as a new app:
  a copy with the old ID keeps its own books and has to be uninstalled by hand.

### Added

- New icon with an infinity symbol, on all platforms, with a themed version for
  Android and light and dark splash screens. The About and licence screens show
  it as well.
- Books in the library show how much of them has been read.
- Arabic is laid out from right to left.
- Separate pauses for question marks and exclamation marks.
- The privacy policy can be read in the app, under About.

### Fixed

- Chinese, Japanese and Thai books are split into words; whole sentences were
  shown before.
- Speeds above 750 words per minute have an effect.
- The pause settings, the font and the orientation apply as chosen.
- Pauses are kept at punctuation that follows a quotation mark or bracket.
- Text before the first heading, and text in books with unusual markup, is no
  longer lost.
- The position is kept when the app is closed while reading.
- Playback stops when you leave the reader, and the screen may then turn off.
- Bookmarks open at the right place, and Back returns to the book.
- A failed import leaves nothing behind, and problems with shared files are
  explained.
- Screens fit small phones and large text.

### Removed

- Reading statistics.
- Test books and test screens that shipped with the app.

[Unreleased]: https://github.com/pasteusernamehere/monoword/compare/v1.1.0...HEAD
[1.1.0]: https://github.com/pasteusernamehere/monoword/compare/v1.0.0...v1.1.0
[1.0.0]: https://github.com/pasteusernamehere/monoword/releases/tag/v1.0.0
