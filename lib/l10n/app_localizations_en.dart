// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get back => 'Back';

  @override
  String get cancel => 'Cancel';

  @override
  String get close => 'Close';

  @override
  String get backToLibrary => 'Back to Library';

  @override
  String get unknownTitle => 'Unknown Title';

  @override
  String get unknownAuthor => 'Unknown Author';

  @override
  String chapterNumber(int number) {
    return 'Chapter $number';
  }

  @override
  String get library => 'Library';

  @override
  String get importBook => 'Import Book';

  @override
  String get libraryLoadError => 'Error loading library';

  @override
  String get libraryLoadErrorHint =>
      'Your books could not be read. Close the app and open it again.';

  @override
  String get libraryEmpty => 'Your library is empty';

  @override
  String get libraryEmptyHint => 'Import an EPUB to get started';

  @override
  String get readingProgress => 'Reading progress';

  @override
  String get removeFromLibrary => 'Remove from Library';

  @override
  String get removeBook => 'Remove Book';

  @override
  String removeBookQuestion(String title) {
    return 'Are you sure you want to remove \"$title\" from your library?';
  }

  @override
  String get remove => 'Remove';

  @override
  String get importBookQuestion => 'Import Book?';

  @override
  String sharedFile(String fileName) {
    return 'You shared: $fileName';
  }

  @override
  String get importing => 'Importing...';

  @override
  String get import => 'Import';

  @override
  String get importErrorFileUnreadable =>
      'Import failed. The file could not be read.';

  @override
  String get importErrorInvalidBook =>
      'Import failed. The file is damaged, protected or not an EPUB.';

  @override
  String get importErrorNotSaved =>
      'Import failed. The book could not be saved. Check that your device has free space.';

  @override
  String importErrorDuplicate(String title) {
    return '\"$title\" is already in your library.';
  }

  @override
  String get shareErrorNotEpub => 'Only EPUB files can be imported.';

  @override
  String shareErrorMultipleFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files were shared.',
      one: '$count file was shared.',
    );
    return '$_temp0 Please share one EPUB file at a time.';
  }

  @override
  String get shareErrorUnreadable => 'The shared file could not be read.';

  @override
  String get openErrorTitle => 'Could not open this book';

  @override
  String get openErrorNotInLibrary => 'The book is not in the library.';

  @override
  String get openErrorFileMissing =>
      'The file of this book is missing. Remove the book and import it again.';

  @override
  String get openErrorUnreadable =>
      'The file of this book could not be read. It may be damaged.';

  @override
  String get startReading => 'Start Reading';

  @override
  String get previousChapter => 'Previous chapter';

  @override
  String get nextChapter => 'Next chapter';

  @override
  String backWords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Back $count words',
      one: 'Back $count word',
    );
    return '$_temp0';
  }

  @override
  String forwardWords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Forward $count words',
      one: 'Forward $count word',
    );
    return '$_temp0';
  }

  @override
  String get play => 'Play';

  @override
  String get tableOfContents => 'Table of Contents';

  @override
  String get chapterLabel => 'Chapter';

  @override
  String get bookLabel => 'Book';

  @override
  String contentsPosition(int position, int count) {
    return '$position of $count in the contents';
  }

  @override
  String chapterMinutesLeft(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'About $minutes minutes left in this chapter',
      one: 'About $minutes minute left in this chapter',
    );
    return '$_temp0';
  }

  @override
  String get chapterLastMinute => 'Less than a minute left in this chapter';

  @override
  String get chapterFinished => 'Chapter finished';

  @override
  String get chapterEmpty => 'This chapter has no text';

  @override
  String percentValue(double value) {
    final intl.NumberFormat valueNumberFormat =
        intl.NumberFormat.percentPattern(localeName);
    final String valueString = valueNumberFormat.format(value);

    return '$valueString';
  }

  @override
  String get addBookmark => 'Add Bookmark';

  @override
  String get viewBookmarks => 'View Bookmarks';

  @override
  String get bookmarkCreated => 'Bookmark created';

  @override
  String get bookmarks => 'Bookmarks';

  @override
  String get bookmarksEmpty => 'No bookmarks yet';

  @override
  String get bookmarksEmptyHint =>
      'Bookmark positions while reading to save them here';

  @override
  String bookmarkPosition(int chapter, int word) {
    return 'Chapter $chapter, Word $word';
  }

  @override
  String get deleteBookmark => 'Delete bookmark';

  @override
  String todayAt(String time) {
    return 'Today at $time';
  }

  @override
  String get yesterday => 'Yesterday';

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: '$count day ago',
    );
    return '$_temp0';
  }

  @override
  String get settings => 'Settings';

  @override
  String get sectionReadingSpeed => 'Reading Speed';

  @override
  String get sectionAppearance => 'Appearance';

  @override
  String get sectionAdvanced => 'Advanced';

  @override
  String get sectionReset => 'Reset';

  @override
  String get sectionAbout => 'About';

  @override
  String get defaultWpm => 'Default WPM';

  @override
  String wordsPerMinute(int count) {
    return '$count words per minute';
  }

  @override
  String get theme => 'Theme';

  @override
  String get optionSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get fontSize => 'Font Size';

  @override
  String fontSizeValue(double size) {
    final intl.NumberFormat sizeNumberFormat =
        intl.NumberFormat.decimalPatternDigits(
          locale: localeName,
          decimalDigits: 1,
        );
    final String sizeString = sizeNumberFormat.format(size);

    return '$sizeString pt';
  }

  @override
  String get fontFamily => 'Font Family';

  @override
  String get fontSerif => 'Serif';

  @override
  String get fontSansSerif => 'Sans-serif';

  @override
  String get fontMonospace => 'Monospace';

  @override
  String get pauseMultipliers => 'Pause Multipliers';

  @override
  String get pauseComma => 'Comma';

  @override
  String get pausePeriod => 'Period';

  @override
  String get pauseQuestionMark => 'Question Mark';

  @override
  String get pauseExclamation => 'Exclamation';

  @override
  String get pauseSemicolon => 'Semicolon';

  @override
  String get pauseColon => 'Colon';

  @override
  String get pauseParagraph => 'Paragraph';

  @override
  String multiplierValue(double value) {
    final intl.NumberFormat valueNumberFormat =
        intl.NumberFormat.decimalPatternDigits(
          locale: localeName,
          decimalDigits: 1,
        );
    final String valueString = valueNumberFormat.format(value);

    return '${valueString}x';
  }

  @override
  String get autoResume => 'Automatic Resume';

  @override
  String get autoResumeHint => 'Resume playback when returning to app';

  @override
  String get screenOrientation => 'Screen Orientation';

  @override
  String get orientationPortrait => 'Portrait';

  @override
  String get orientationLandscape => 'Landscape';

  @override
  String get keepScreenAwake => 'Keep Screen Awake';

  @override
  String get keepScreenAwakeHint =>
      'Prevent screen from sleeping during reading';

  @override
  String get resetToDefaults => 'Reset to Defaults';

  @override
  String get resetToDefaultsHint =>
      'Restore all settings to their default values';

  @override
  String get resetAllSettings => 'Reset All Settings';

  @override
  String get resetWarning =>
      'This will restore all settings to their default values. This action cannot be undone.';

  @override
  String get reset => 'Reset';

  @override
  String get settingsReset => 'Settings reset to defaults';

  @override
  String get aboutMonoWord => 'About MonoWord';

  @override
  String get aboutMonoWordHint => 'App information and open source licenses';

  @override
  String version(String version) {
    return 'Version $version';
  }

  @override
  String get aboutThisApp => 'About This App';

  @override
  String get appDescription =>
      'MonoWord is a polished, offline-first RSVP (Rapid Serial Visual Presentation) speed reading application with EPUB support.';

  @override
  String get privacy => 'Privacy';

  @override
  String get privacySummary => 'MonoWord collects no data and works offline.';

  @override
  String get readPrivacyPolicy => 'Read Privacy Policy';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get copyright => 'Copyright';

  @override
  String get independentDeveloper => 'Independent Developer';

  @override
  String get license => 'License';

  @override
  String get openSourceLicenses => 'Open Source Licenses';

  @override
  String get openSourceLicensesHint =>
      'This software uses third-party open source components. View the licenses below for details.';

  @override
  String get viewOpenSourceLicenses => 'View Open Source Licenses';
}
