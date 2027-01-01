# Architecture

MonoWord is one Flutter app without a server. Each feature has its own folder,
and features share the code in `core`.

```
lib/
├── main.dart            starts the app, loads the ICU data
├── app/                 routes and themes
├── core/
│   ├── i18n/            language detection, punctuation and direction per language
│   ├── models/          books, words, pause settings
│   ├── platform/        interfaces to plugins, and their implementations
│   ├── services/        HTML to text, tokenizer, word complexity, timing
│   └── storage/         the Drift database
├── l10n/                the app's text in each language, and the generated code
└── features/
    ├── epub_import/     parsing, importing from the picker or a share
    ├── library/         the list of books
    ├── reader/          the reading screen
    ├── bookmarks/       the bookmarks of a book
    └── settings/        settings, About, privacy policy and licences
```

A feature has `application` (Riverpod notifiers, no widgets) and `presentation`
(widgets, no database or file access).

## From file to word

```mermaid
flowchart LR
    A[File picker or share] --> B[ImportController]
    B -->|file| C[(App storage)]
    B -->|title, author, cover| D[(Database)]
    C --> E[EpubParserService]
    E -->|HTML of a chapter| F[htmlToText]
    F -->|paragraphs| G[WordTokenizer]
    G -->|words with pauses| H[TimingEngine]
    H -->|current word| I[Reader screen]
```

1. `ImportController` refuses a file whose SHA-256 is already in the library.
   Otherwise it stores the file under a safe name and saves the book. If
   any step fails, it removes what it stored.
2. `EpubReaderController` opens the book and parses chapters when they are
   needed.
3. `LanguageDetector` picks a language from the text, helped by the language the
   book declares. `WordTokenizer` splits the text with ICU, which is what makes
   Chinese, Japanese and Thai work: they have no spaces.
4. `TimingEngine` shows each word for `60 / WPM` seconds, times its complexity (1
   to 2.5) and the pause for its punctuation or for a new paragraph.

## Data

A SQLite database, `db.sqlite`, in the app's documents folder:

```mermaid
erDiagram
    books ||--o| reading_progress : "position"
    books ||--o{ bookmarks : "saved places"

    books {
        INTEGER id PK
        TEXT title "empty if the book has none"
        TEXT author "nullable"
        TEXT storage_key "file name in epubs/"
        TEXT content_hash UK "SHA-256 of the file"
        BLOB cover_image_bytes "nullable"
        INTEGER imported_at "Unix seconds"
    }
    reading_progress {
        INTEGER id PK
        INTEGER book_id FK
        INTEGER chapter_index "from 0"
        INTEGER word_index "from 0, within the chapter"
        INTEGER updated_at "Unix seconds"
        REAL percent "0 to 100, of the book"
    }
    bookmarks {
        INTEGER id PK
        INTEGER book_id FK
        INTEGER chapter_index "from 0"
        INTEGER word_index "from 0, within the chapter"
        INTEGER created_at "Unix seconds"
    }
    settings {
        TEXT key PK
        TEXT value
    }
```

`test/unit/database_diagram_test.dart` fails if the diagram and the schema
differ. Two rules are kept by the code in `AppDatabase`, not by SQLite:

- **Foreign keys are declared but not enforced**, since the app does not turn on
  `PRAGMA foreign_keys`. `deleteBook` removes the progress and bookmarks of a
  book; deleting the row in another way would leave them behind.
- **A book has at most one row of progress** because `saveProgress` replaces the
  old one. No constraint prevents a second.

The EPUB files are in `epubs`, next to the database.

## Decisions

- **Settings are listened to, not watched.** Watching them would rebuild the
  reader's notifier and drop the open book.
- **The position is saved** on pause, when moving to another word or chapter, and
  when the app goes to the background.
- **Duplicates are found by content.** Only an identical file is refused. Titles
  are no guide: two editions or volumes can share one.
- **Pages without text at the start are not chapters.** They hold the cover, which
  the app shows by itself when a book is first opened. A cover page with text
  stays in the contents and is skipped when moving between chapters.
- **Every chapter counts the same** in the progress of a book. Real lengths would
  mean reading the whole book first. For the same reason the time left is shown
  for the chapter only.
- **No fixed reading point (ORP).** Words are centred. An earlier version
  highlighted a letter, which was removed.
- **ICU data comes with the native library.** Smaller data files were bundled
  once, but they lacked the word segmentation.
- **The app follows the device's language**, or the one chosen for it in the
  settings of Android 13 and iOS, so it has no setting of its own. The country is
  kept, because it decides the order of a date. This is separate from the
  language of a book, which `core/i18n` handles.
- **The licence page builds itself.** `showLicensePage` lists the licence of every
  package in the app, including indirect ones.

The documents in [superpowers](superpowers) are the plans from which some
features were built. They describe the state at that time, not the current code.
