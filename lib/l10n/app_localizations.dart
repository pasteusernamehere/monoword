import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('de'),
    Locale('es'),
    Locale('fr'),
  ];

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @backToLibrary.
  ///
  /// In en, this message translates to:
  /// **'Back to Library'**
  String get backToLibrary;

  /// Shown for a book that does not name its title.
  ///
  /// In en, this message translates to:
  /// **'Unknown Title'**
  String get unknownTitle;

  /// Shown for a book that does not name its author.
  ///
  /// In en, this message translates to:
  /// **'Unknown Author'**
  String get unknownAuthor;

  /// Shown for a chapter without a title.
  ///
  /// In en, this message translates to:
  /// **'Chapter {number}'**
  String chapterNumber(int number);

  /// No description provided for @library.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get library;

  /// No description provided for @importBook.
  ///
  /// In en, this message translates to:
  /// **'Import Book'**
  String get importBook;

  /// No description provided for @libraryLoadError.
  ///
  /// In en, this message translates to:
  /// **'Error loading library'**
  String get libraryLoadError;

  /// No description provided for @libraryLoadErrorHint.
  ///
  /// In en, this message translates to:
  /// **'Your books could not be read. Close the app and open it again.'**
  String get libraryLoadErrorHint;

  /// No description provided for @libraryEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your library is empty'**
  String get libraryEmpty;

  /// No description provided for @libraryEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Import an EPUB to get started'**
  String get libraryEmptyHint;

  /// Read by screen readers for the progress bar of a book.
  ///
  /// In en, this message translates to:
  /// **'Reading progress'**
  String get readingProgress;

  /// No description provided for @removeFromLibrary.
  ///
  /// In en, this message translates to:
  /// **'Remove from Library'**
  String get removeFromLibrary;

  /// No description provided for @removeBook.
  ///
  /// In en, this message translates to:
  /// **'Remove Book'**
  String get removeBook;

  /// No description provided for @removeBookQuestion.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to remove \"{title}\" from your library?'**
  String removeBookQuestion(String title);

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @importBookQuestion.
  ///
  /// In en, this message translates to:
  /// **'Import Book?'**
  String get importBookQuestion;

  /// No description provided for @sharedFile.
  ///
  /// In en, this message translates to:
  /// **'You shared: {fileName}'**
  String sharedFile(String fileName);

  /// No description provided for @importing.
  ///
  /// In en, this message translates to:
  /// **'Importing...'**
  String get importing;

  /// No description provided for @import.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get import;

  /// No description provided for @importErrorFileUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Import failed. The file could not be read.'**
  String get importErrorFileUnreadable;

  /// No description provided for @importErrorInvalidBook.
  ///
  /// In en, this message translates to:
  /// **'Import failed. The file is damaged, protected or not an EPUB.'**
  String get importErrorInvalidBook;

  /// No description provided for @importErrorNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Import failed. The book could not be saved. Check that your device has free space.'**
  String get importErrorNotSaved;

  /// No description provided for @importErrorDuplicate.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" is already in your library.'**
  String importErrorDuplicate(String title);

  /// No description provided for @shareErrorNotEpub.
  ///
  /// In en, this message translates to:
  /// **'Only EPUB files can be imported.'**
  String get shareErrorNotEpub;

  /// No description provided for @shareErrorMultipleFiles.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} file was shared.} other{{count} files were shared.}} Please share one EPUB file at a time.'**
  String shareErrorMultipleFiles(int count);

  /// No description provided for @shareErrorUnreadable.
  ///
  /// In en, this message translates to:
  /// **'The shared file could not be read.'**
  String get shareErrorUnreadable;

  /// No description provided for @openErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not open this book'**
  String get openErrorTitle;

  /// No description provided for @openErrorNotInLibrary.
  ///
  /// In en, this message translates to:
  /// **'The book is not in the library.'**
  String get openErrorNotInLibrary;

  /// No description provided for @openErrorFileMissing.
  ///
  /// In en, this message translates to:
  /// **'The file of this book is missing. Remove the book and import it again.'**
  String get openErrorFileMissing;

  /// No description provided for @openErrorUnreadable.
  ///
  /// In en, this message translates to:
  /// **'The file of this book could not be read. It may be damaged.'**
  String get openErrorUnreadable;

  /// No description provided for @startReading.
  ///
  /// In en, this message translates to:
  /// **'Start Reading'**
  String get startReading;

  /// No description provided for @previousChapter.
  ///
  /// In en, this message translates to:
  /// **'Previous chapter'**
  String get previousChapter;

  /// No description provided for @nextChapter.
  ///
  /// In en, this message translates to:
  /// **'Next chapter'**
  String get nextChapter;

  /// No description provided for @backWords.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Back {count} word} other{Back {count} words}}'**
  String backWords(int count);

  /// No description provided for @forwardWords.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Forward {count} word} other{Forward {count} words}}'**
  String forwardWords(int count);

  /// No description provided for @play.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// No description provided for @tableOfContents.
  ///
  /// In en, this message translates to:
  /// **'Table of Contents'**
  String get tableOfContents;

  /// Beside the percentage of the chapter that has been read.
  ///
  /// In en, this message translates to:
  /// **'Chapter'**
  String get chapterLabel;

  /// Beside the percentage of the book that has been read.
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get bookLabel;

  /// Which entry of the table of contents is open. Entries can be parts or covers, so their numbers differ from those in chapter titles.
  ///
  /// In en, this message translates to:
  /// **'{position} of {count} in the contents'**
  String contentsPosition(int position, int count);

  /// No description provided for @chapterMinutesLeft.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, one{About {minutes} minute left in this chapter} other{About {minutes} minutes left in this chapter}}'**
  String chapterMinutesLeft(int minutes);

  /// No description provided for @chapterLastMinute.
  ///
  /// In en, this message translates to:
  /// **'Less than a minute left in this chapter'**
  String get chapterLastMinute;

  /// No description provided for @chapterFinished.
  ///
  /// In en, this message translates to:
  /// **'Chapter finished'**
  String get chapterFinished;

  /// No description provided for @chapterEmpty.
  ///
  /// In en, this message translates to:
  /// **'This chapter has no text'**
  String get chapterEmpty;

  /// No description provided for @percentValue.
  ///
  /// In en, this message translates to:
  /// **'{value}'**
  String percentValue(double value);

  /// No description provided for @addBookmark.
  ///
  /// In en, this message translates to:
  /// **'Add Bookmark'**
  String get addBookmark;

  /// No description provided for @viewBookmarks.
  ///
  /// In en, this message translates to:
  /// **'View Bookmarks'**
  String get viewBookmarks;

  /// No description provided for @bookmarkCreated.
  ///
  /// In en, this message translates to:
  /// **'Bookmark created'**
  String get bookmarkCreated;

  /// No description provided for @bookmarks.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get bookmarks;

  /// No description provided for @bookmarksEmpty.
  ///
  /// In en, this message translates to:
  /// **'No bookmarks yet'**
  String get bookmarksEmpty;

  /// No description provided for @bookmarksEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Bookmark positions while reading to save them here'**
  String get bookmarksEmptyHint;

  /// No description provided for @bookmarkPosition.
  ///
  /// In en, this message translates to:
  /// **'Chapter {chapter}, Word {word}'**
  String bookmarkPosition(int chapter, int word);

  /// No description provided for @deleteBookmark.
  ///
  /// In en, this message translates to:
  /// **'Delete bookmark'**
  String get deleteBookmark;

  /// No description provided for @todayAt.
  ///
  /// In en, this message translates to:
  /// **'Today at {time}'**
  String todayAt(String time);

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @daysAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} day ago} other{{count} days ago}}'**
  String daysAgo(int count);

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @sectionReadingSpeed.
  ///
  /// In en, this message translates to:
  /// **'Reading Speed'**
  String get sectionReadingSpeed;

  /// No description provided for @sectionAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get sectionAppearance;

  /// No description provided for @sectionAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get sectionAdvanced;

  /// No description provided for @sectionReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get sectionReset;

  /// No description provided for @sectionAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get sectionAbout;

  /// WPM: words per minute.
  ///
  /// In en, this message translates to:
  /// **'Default WPM'**
  String get defaultWpm;

  /// No description provided for @wordsPerMinute.
  ///
  /// In en, this message translates to:
  /// **'{count} words per minute'**
  String wordsPerMinute(int count);

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// Follow the device, for the theme, font and orientation.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get optionSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @fontSize.
  ///
  /// In en, this message translates to:
  /// **'Font Size'**
  String get fontSize;

  /// No description provided for @fontSizeValue.
  ///
  /// In en, this message translates to:
  /// **'{size} pt'**
  String fontSizeValue(double size);

  /// No description provided for @fontFamily.
  ///
  /// In en, this message translates to:
  /// **'Font Family'**
  String get fontFamily;

  /// No description provided for @fontSerif.
  ///
  /// In en, this message translates to:
  /// **'Serif'**
  String get fontSerif;

  /// No description provided for @fontSansSerif.
  ///
  /// In en, this message translates to:
  /// **'Sans-serif'**
  String get fontSansSerif;

  /// No description provided for @fontMonospace.
  ///
  /// In en, this message translates to:
  /// **'Monospace'**
  String get fontMonospace;

  /// How much longer a word stays before each punctuation mark.
  ///
  /// In en, this message translates to:
  /// **'Pause Multipliers'**
  String get pauseMultipliers;

  /// No description provided for @pauseComma.
  ///
  /// In en, this message translates to:
  /// **'Comma'**
  String get pauseComma;

  /// No description provided for @pausePeriod.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get pausePeriod;

  /// No description provided for @pauseQuestionMark.
  ///
  /// In en, this message translates to:
  /// **'Question Mark'**
  String get pauseQuestionMark;

  /// No description provided for @pauseExclamation.
  ///
  /// In en, this message translates to:
  /// **'Exclamation'**
  String get pauseExclamation;

  /// No description provided for @pauseSemicolon.
  ///
  /// In en, this message translates to:
  /// **'Semicolon'**
  String get pauseSemicolon;

  /// No description provided for @pauseColon.
  ///
  /// In en, this message translates to:
  /// **'Colon'**
  String get pauseColon;

  /// No description provided for @pauseParagraph.
  ///
  /// In en, this message translates to:
  /// **'Paragraph'**
  String get pauseParagraph;

  /// No description provided for @multiplierValue.
  ///
  /// In en, this message translates to:
  /// **'{value}x'**
  String multiplierValue(double value);

  /// No description provided for @autoResume.
  ///
  /// In en, this message translates to:
  /// **'Automatic Resume'**
  String get autoResume;

  /// No description provided for @autoResumeHint.
  ///
  /// In en, this message translates to:
  /// **'Resume playback when returning to app'**
  String get autoResumeHint;

  /// No description provided for @screenOrientation.
  ///
  /// In en, this message translates to:
  /// **'Screen Orientation'**
  String get screenOrientation;

  /// No description provided for @orientationPortrait.
  ///
  /// In en, this message translates to:
  /// **'Portrait'**
  String get orientationPortrait;

  /// No description provided for @orientationLandscape.
  ///
  /// In en, this message translates to:
  /// **'Landscape'**
  String get orientationLandscape;

  /// No description provided for @keepScreenAwake.
  ///
  /// In en, this message translates to:
  /// **'Keep Screen Awake'**
  String get keepScreenAwake;

  /// No description provided for @keepScreenAwakeHint.
  ///
  /// In en, this message translates to:
  /// **'Prevent screen from sleeping during reading'**
  String get keepScreenAwakeHint;

  /// No description provided for @resetToDefaults.
  ///
  /// In en, this message translates to:
  /// **'Reset to Defaults'**
  String get resetToDefaults;

  /// No description provided for @resetToDefaultsHint.
  ///
  /// In en, this message translates to:
  /// **'Restore all settings to their default values'**
  String get resetToDefaultsHint;

  /// No description provided for @resetAllSettings.
  ///
  /// In en, this message translates to:
  /// **'Reset All Settings'**
  String get resetAllSettings;

  /// No description provided for @resetWarning.
  ///
  /// In en, this message translates to:
  /// **'This will restore all settings to their default values. This action cannot be undone.'**
  String get resetWarning;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @settingsReset.
  ///
  /// In en, this message translates to:
  /// **'Settings reset to defaults'**
  String get settingsReset;

  /// No description provided for @aboutMonoWord.
  ///
  /// In en, this message translates to:
  /// **'About MonoWord'**
  String get aboutMonoWord;

  /// No description provided for @aboutMonoWordHint.
  ///
  /// In en, this message translates to:
  /// **'App information and open source licenses'**
  String get aboutMonoWordHint;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String version(String version);

  /// No description provided for @aboutThisApp.
  ///
  /// In en, this message translates to:
  /// **'About This App'**
  String get aboutThisApp;

  /// No description provided for @appDescription.
  ///
  /// In en, this message translates to:
  /// **'MonoWord is a polished, offline-first RSVP (Rapid Serial Visual Presentation) speed reading application with EPUB support.'**
  String get appDescription;

  /// No description provided for @privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacy;

  /// No description provided for @privacySummary.
  ///
  /// In en, this message translates to:
  /// **'MonoWord collects no data and works offline.'**
  String get privacySummary;

  /// No description provided for @readPrivacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Read Privacy Policy'**
  String get readPrivacyPolicy;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicy;

  /// No description provided for @copyright.
  ///
  /// In en, this message translates to:
  /// **'Copyright'**
  String get copyright;

  /// No description provided for @independentDeveloper.
  ///
  /// In en, this message translates to:
  /// **'Independent Developer'**
  String get independentDeveloper;

  /// No description provided for @license.
  ///
  /// In en, this message translates to:
  /// **'License'**
  String get license;

  /// No description provided for @openSourceLicenses.
  ///
  /// In en, this message translates to:
  /// **'Open Source Licenses'**
  String get openSourceLicenses;

  /// No description provided for @openSourceLicensesHint.
  ///
  /// In en, this message translates to:
  /// **'This software uses third-party open source components. View the licenses below for details.'**
  String get openSourceLicensesHint;

  /// No description provided for @viewOpenSourceLicenses.
  ///
  /// In en, this message translates to:
  /// **'View Open Source Licenses'**
  String get viewOpenSourceLicenses;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en', 'es', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
