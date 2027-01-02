# AGENTS.md

Rules for everyone, human or AI, who changes MonoWord. MonoWord is a Flutter app
that reads EPUB books one word at a time (RSVP, rapid serial visual
presentation). It targets Android and iOS, works offline and collects nothing.

- What the app does: [README.md](README.md), [docs/USER_GUIDE.md](docs/USER_GUIDE.md)
- How the code is organised: [docs/architecture.md](docs/architecture.md)

## Definition of done

A change is done when all of these hold. Run the checks; do not assume.

1. `flutter analyze` reports "No issues found!".
2. `flutter test` passes.
3. Every feature and bug fix has a test that fails without it.
4. Changes to a screen or a plugin pass on an emulator as well.
5. The documents that mention the changed behaviour are updated.

If a check fails or was not run, say so. Do not claim success.

## Commands

```bash
flutter pub get
dart run build_runner build        # after changing lib/core/storage/database.dart
flutter gen-l10n                   # after changing lib/l10n/*.arb
flutter analyze
flutter test                       # unit, widget and flow tests, under a minute
flutter test test/flows/reader_test.dart --plain-name 'part of a test name'

# On a device or emulator (flutter devices lists the IDs)
flutter test integration_test/app_test.dart -d emulator-5554
flutter test integration_test/device_test.dart -d emulator-5554

flutter build apk --release
python3 -m unittest discover tool -p '*_test.py'   # after changing tool/release.py
python3 tool/generate_icons.py     # after changing assets/branding/*.svg
```

If Android resource linking fails after files under `res/` were removed, run
`flutter clean` and build again.

## Code

- Import `package:material_ui/material_ui.dart`, never
  `package:flutter/material.dart`.
- Use relative imports inside `lib/`.
- Navigate by name with `RouteNames`; do not write paths in screens.
- State lives in Riverpod notifiers under `features/*/application`. Widgets
  contain no database or file access.
- After an `await` in a notifier, check `if (!ref.mounted) return;` before
  writing `state`. In a widget, check `mounted`.
- `EpubReaderController` listens to the settings and must not watch them: a
  rebuild would drop the open book.
- Reach plugins through the interfaces in `core/platform`, so tests can replace
  them.
- Log with `developer.log(..., name: 'ClassName')`. No `print()`.
- Text comes from `context.l10n`; see [Text and languages](#text-and-languages).
- Colours come from the theme. Do not hard-code them in widgets.
- Delete code that nothing uses, along with its tests, settings and packages.
- Comments explain why, not what. `// ignore:` needs a reason beside it.

### Database

`lib/core/storage/database.dart` is the Drift schema; `database.g.dart` is
generated and committed. Run `build_runner` after changing the schema, and update
the diagram in `docs/architecture.md`; a test compares the two.

The app is released, and people keep their libraries when they update. Every
schema change raises `schemaVersion` and needs a migration, with a test that
upgrades a database with data in it. Version 1 is the schema of 1.1.0, the first
public release; the tables of 1.0.0 differ, but it was never published.

### Text and languages

English is in `lib/l10n/app_en.arb`, each translation in `app_<language>.arb`.
The Dart files that `flutter gen-l10n` makes from them are committed.

- Add a message to every language in the same change; `l10n_test.dart` fails if
  one lacks it, or if a widget contains text of its own.
- Notifiers and services report what happened as a type, such as `ImportError`,
  and the widgets put it into words.
- Store values that do not depend on the language, and translate them when they
  are shown.
- Let the text wrap: German and French need more room than English.
- A new language also needs `docs/PRIVACY_POLICY.<language>.md` (listed in
  `pubspec.yaml`), `locales_config.xml` for Android, and `CFBundleLocalizations`
  and `knownRegions` for iOS. Have a fluent speaker read it before a release.

### Privacy

- No analytics, tracking or advertising.
- The release build has no internet permission; `release_build_test.dart` fails
  if one appears.
- Never log or transmit what a book contains.

## Tests

| Where | What |
|---|---|
| `test/unit` | Logic without screens: parser, tokenizer, timing, controllers |
| `test/flows` | What a user does, in the real app with an in-memory database |
| `test/widget` | Every screen at different sizes and text scales |
| `integration_test/app_test.dart` | Runs `test/flows` on a device |
| `integration_test/device_test.dart` | Real database, files and plugins; only the file picker is replaced |
| `test/helpers` | `TestApp` drives the app; `buildEpub` makes books |

- Assert what a user or another part of the code can observe: the text on the
  screen, a row in the database, a state value. `expect(true, isTrue)` proves
  nothing.
- After navigating, assert that the destination is shown.
- Write a flow with `TestApp`, so that it runs in both places. Use its `tap`,
  `settle` and `run` methods instead of `pumpAndSettle` and fixed delays.
- Build a small book with `buildEpub`. Add a fixture only for a file that a
  builder cannot imitate.
- No `print()` in tests, and no state shared between tests.
- For a bug, first write the test that shows it.

## Git

Branches and messages follow
[Conventional Commits 1.0.0](https://www.conventionalcommits.org/en/v1.0.0/).

### Branches

Never commit to `main`. Create a branch named after the kind of change:

```
<type>/<short-description>      fix/paragraph-pauses, feat/font-choice
```

### Commit messages

```
<type>(<scope>): <summary>

<what was wrong or missing, what changed, and why>

Tested: <commands that were run and their results>

BREAKING CHANGE: <what stops working and what to do about it>
Closes #<issue>
```

- **Type**: `feat`, `fix`, `refactor`, `perf`, `test`, `docs`, `build`, `ci` or
  `chore`.
- **Scope** (optional): the feature or part, such as `reader`, `import`,
  `library`, `settings`, `storage`, `theme`.
- **Summary**: imperative ("add", not "added"), at most 72 characters, no full
  stop.
- **Body**: wrapped at 72 characters. Explain the reason; the diff shows the
  rest.
- **Footers**: only those that apply. Put `!` before the colon for a breaking
  change, which includes dropping a column or changing the app ID.

Example:

```
fix(reader): keep the position when the app is closed while reading

The position was only saved on pause, so closing the app during playback
lost everything since the last pause. It is now saved when the app goes
to the background.

Tested: flutter analyze, flutter test, app_test.dart on Android 16.
```

One commit holds one logical change, and the analyzer and the tests pass at
every commit. Never commit keys, `android/key.properties` or keystores.

### Pull requests

The title uses the format of a commit summary. The description says what changed,
why, and how it was tested, with screenshots for visible changes. CI must pass.

## Dependencies

Dependabot proposes updates every week; `.github/dependabot.yml` configures it.
Its branch names and commit bodies are exempt from the rules above.

- Do not adopt a version within 3 days of its release. This also holds for
  security fixes, for updates made by hand, and for the indirect packages that
  change in `pubspec.lock`. Check the release dates before merging.
- After an update of Drift, run `build_runner` and commit `database.g.dart` if it
  changed.
- An update of a plugin needs the tests on an emulator, like any other change to
  a plugin.
- Dependabot does not update Flutter. Change `FLUTTER_VERSION` by hand, in both
  workflows.

## Releases

Follow [docs/RELEASING.md](docs/RELEASING.md). Push a tag or upload to Google Play
only when the owner asks for it.
