// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get back => 'Zurück';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get close => 'Schließen';

  @override
  String get backToLibrary => 'Zurück zur Bibliothek';

  @override
  String get unknownTitle => 'Unbekannter Titel';

  @override
  String get unknownAuthor => 'Unbekannter Autor';

  @override
  String chapterNumber(int number) {
    return 'Kapitel $number';
  }

  @override
  String get library => 'Bibliothek';

  @override
  String get importBook => 'Buch importieren';

  @override
  String get libraryLoadError => 'Fehler beim Laden der Bibliothek';

  @override
  String get libraryLoadErrorHint =>
      'Deine Bücher konnten nicht gelesen werden. Schließe die App und öffne sie erneut.';

  @override
  String get libraryEmpty => 'Deine Bibliothek ist leer';

  @override
  String get libraryEmptyHint => 'Importiere ein EPUB, um loszulegen';

  @override
  String get readingProgress => 'Lesefortschritt';

  @override
  String get removeFromLibrary => 'Aus der Bibliothek entfernen';

  @override
  String get removeBook => 'Buch entfernen';

  @override
  String removeBookQuestion(String title) {
    return 'Möchtest du „$title“ wirklich aus deiner Bibliothek entfernen?';
  }

  @override
  String get remove => 'Entfernen';

  @override
  String get importBookQuestion => 'Buch importieren?';

  @override
  String sharedFile(String fileName) {
    return 'Du hast geteilt: $fileName';
  }

  @override
  String get importing => 'Wird importiert …';

  @override
  String get import => 'Importieren';

  @override
  String get importErrorFileUnreadable =>
      'Import fehlgeschlagen. Die Datei konnte nicht gelesen werden.';

  @override
  String get importErrorInvalidBook =>
      'Import fehlgeschlagen. Die Datei ist beschädigt, geschützt oder kein EPUB.';

  @override
  String get importErrorNotSaved =>
      'Import fehlgeschlagen. Das Buch konnte nicht gespeichert werden. Prüfe, ob auf deinem Gerät genug Speicherplatz frei ist.';

  @override
  String importErrorDuplicate(String title) {
    return '„$title“ ist bereits in deiner Bibliothek.';
  }

  @override
  String get shareErrorNotEpub => 'Nur EPUB-Dateien können importiert werden.';

  @override
  String shareErrorMultipleFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien wurden geteilt.',
      one: '$count Datei wurde geteilt.',
    );
    return '$_temp0 Bitte teile immer nur eine EPUB-Datei.';
  }

  @override
  String get shareErrorUnreadable =>
      'Die geteilte Datei konnte nicht gelesen werden.';

  @override
  String get openErrorTitle => 'Dieses Buch konnte nicht geöffnet werden';

  @override
  String get openErrorNotInLibrary => 'Das Buch ist nicht in der Bibliothek.';

  @override
  String get openErrorFileMissing =>
      'Die Datei dieses Buches fehlt. Entferne das Buch und importiere es erneut.';

  @override
  String get openErrorUnreadable =>
      'Die Datei dieses Buches konnte nicht gelesen werden. Möglicherweise ist sie beschädigt.';

  @override
  String get startReading => 'Lesen beginnen';

  @override
  String get previousChapter => 'Vorheriges Kapitel';

  @override
  String get nextChapter => 'Nächstes Kapitel';

  @override
  String backWords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Wörter zurück',
      one: '$count Wort zurück',
    );
    return '$_temp0';
  }

  @override
  String forwardWords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Wörter vor',
      one: '$count Wort vor',
    );
    return '$_temp0';
  }

  @override
  String get play => 'Abspielen';

  @override
  String get tableOfContents => 'Inhaltsverzeichnis';

  @override
  String get chapterLabel => 'Kapitel';

  @override
  String get bookLabel => 'Buch';

  @override
  String contentsPosition(int position, int count) {
    return '$position von $count im Inhaltsverzeichnis';
  }

  @override
  String chapterMinutesLeft(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Noch etwa $minutes Minuten in diesem Kapitel',
      one: 'Noch etwa $minutes Minute in diesem Kapitel',
    );
    return '$_temp0';
  }

  @override
  String get chapterLastMinute =>
      'Noch weniger als eine Minute in diesem Kapitel';

  @override
  String get chapterFinished => 'Kapitel beendet';

  @override
  String get chapterEmpty => 'Dieses Kapitel enthält keinen Text';

  @override
  String percentValue(double value) {
    final intl.NumberFormat valueNumberFormat =
        intl.NumberFormat.percentPattern(localeName);
    final String valueString = valueNumberFormat.format(value);

    return '$valueString';
  }

  @override
  String get addBookmark => 'Lesezeichen hinzufügen';

  @override
  String get viewBookmarks => 'Lesezeichen anzeigen';

  @override
  String get bookmarkCreated => 'Lesezeichen hinzugefügt';

  @override
  String get bookmarks => 'Lesezeichen';

  @override
  String get bookmarksEmpty => 'Noch keine Lesezeichen';

  @override
  String get bookmarksEmptyHint =>
      'Setze beim Lesen Lesezeichen, um sie hier zu speichern';

  @override
  String bookmarkPosition(int chapter, int word) {
    return 'Kapitel $chapter, Wort $word';
  }

  @override
  String get deleteBookmark => 'Lesezeichen löschen';

  @override
  String todayAt(String time) {
    return 'Heute um $time';
  }

  @override
  String get yesterday => 'Gestern';

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vor $count Tagen',
      one: 'Vor $count Tag',
    );
    return '$_temp0';
  }

  @override
  String get settings => 'Einstellungen';

  @override
  String get sectionReadingSpeed => 'Lesegeschwindigkeit';

  @override
  String get sectionAppearance => 'Darstellung';

  @override
  String get sectionAdvanced => 'Erweitert';

  @override
  String get sectionReset => 'Zurücksetzen';

  @override
  String get sectionAbout => 'Info';

  @override
  String get defaultWpm => 'Standardgeschwindigkeit';

  @override
  String wordsPerMinute(int count) {
    return '$count Wörter pro Minute';
  }

  @override
  String get theme => 'Design';

  @override
  String get optionSystem => 'System';

  @override
  String get themeLight => 'Hell';

  @override
  String get themeDark => 'Dunkel';

  @override
  String get fontSize => 'Schriftgröße';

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
  String get fontFamily => 'Schriftart';

  @override
  String get fontSerif => 'Mit Serifen';

  @override
  String get fontSansSerif => 'Serifenlos';

  @override
  String get fontMonospace => 'Dicktengleich';

  @override
  String get pauseMultipliers => 'Pausenmultiplikatoren';

  @override
  String get pauseComma => 'Komma';

  @override
  String get pausePeriod => 'Punkt';

  @override
  String get pauseQuestionMark => 'Fragezeichen';

  @override
  String get pauseExclamation => 'Ausrufezeichen';

  @override
  String get pauseSemicolon => 'Semikolon';

  @override
  String get pauseColon => 'Doppelpunkt';

  @override
  String get pauseParagraph => 'Absatz';

  @override
  String multiplierValue(double value) {
    final intl.NumberFormat valueNumberFormat =
        intl.NumberFormat.decimalPatternDigits(
          locale: localeName,
          decimalDigits: 1,
        );
    final String valueString = valueNumberFormat.format(value);

    return '$valueString×';
  }

  @override
  String get autoResume => 'Automatisch fortsetzen';

  @override
  String get autoResumeHint => 'Wiedergabe bei Rückkehr zur App fortsetzen';

  @override
  String get screenOrientation => 'Bildschirmausrichtung';

  @override
  String get orientationPortrait => 'Hochformat';

  @override
  String get orientationLandscape => 'Querformat';

  @override
  String get keepScreenAwake => 'Bildschirm eingeschaltet lassen';

  @override
  String get keepScreenAwakeHint =>
      'Verhindert, dass sich der Bildschirm beim Lesen ausschaltet';

  @override
  String get resetToDefaults => 'Auf Standardwerte zurücksetzen';

  @override
  String get resetToDefaultsHint =>
      'Alle Einstellungen auf ihre Standardwerte zurücksetzen';

  @override
  String get resetAllSettings => 'Alle Einstellungen zurücksetzen';

  @override
  String get resetWarning =>
      'Alle Einstellungen werden auf ihre Standardwerte zurückgesetzt. Das kann nicht rückgängig gemacht werden.';

  @override
  String get reset => 'Zurücksetzen';

  @override
  String get settingsReset => 'Einstellungen zurückgesetzt';

  @override
  String get aboutMonoWord => 'Über MonoWord';

  @override
  String get aboutMonoWordHint => 'App-Informationen und Open-Source-Lizenzen';

  @override
  String version(String version) {
    return 'Version $version';
  }

  @override
  String get aboutThisApp => 'Über diese App';

  @override
  String get appDescription =>
      'MonoWord ist eine ausgereifte Schnelllese-App nach dem RSVP-Verfahren (Rapid Serial Visual Presentation), die offline funktioniert und EPUB unterstützt.';

  @override
  String get privacy => 'Datenschutz';

  @override
  String get privacySummary =>
      'MonoWord erhebt keine Daten und funktioniert offline.';

  @override
  String get readPrivacyPolicy => 'Datenschutzerklärung lesen';

  @override
  String get privacyPolicy => 'Datenschutzerklärung';

  @override
  String get copyright => 'Urheberrecht';

  @override
  String get independentDeveloper => 'Unabhängiger Entwickler';

  @override
  String get license => 'Lizenz';

  @override
  String get openSourceLicenses => 'Open-Source-Lizenzen';

  @override
  String get openSourceLicensesHint =>
      'Diese Software verwendet Open-Source-Komponenten von Drittanbietern. Einzelheiten stehen in den folgenden Lizenzen.';

  @override
  String get viewOpenSourceLicenses => 'Open-Source-Lizenzen anzeigen';
}
