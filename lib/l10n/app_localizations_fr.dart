// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get back => 'Retour';

  @override
  String get cancel => 'Annuler';

  @override
  String get close => 'Fermer';

  @override
  String get backToLibrary => 'Retour à la bibliothèque';

  @override
  String get unknownTitle => 'Titre inconnu';

  @override
  String get unknownAuthor => 'Auteur inconnu';

  @override
  String chapterNumber(int number) {
    return 'Chapitre $number';
  }

  @override
  String get library => 'Bibliothèque';

  @override
  String get importBook => 'Importer un livre';

  @override
  String get libraryLoadError => 'Impossible de charger la bibliothèque';

  @override
  String get libraryLoadErrorHint =>
      'Vos livres n’ont pas pu être lus. Fermez l’application et rouvrez-la.';

  @override
  String get libraryEmpty => 'Votre bibliothèque est vide';

  @override
  String get libraryEmptyHint => 'Importez un EPUB pour commencer';

  @override
  String get readingProgress => 'Progression de la lecture';

  @override
  String get removeFromLibrary => 'Retirer de la bibliothèque';

  @override
  String get removeBook => 'Retirer le livre';

  @override
  String removeBookQuestion(String title) {
    return 'Voulez-vous vraiment retirer « $title » de votre bibliothèque ?';
  }

  @override
  String get remove => 'Retirer';

  @override
  String get importBookQuestion => 'Importer le livre ?';

  @override
  String sharedFile(String fileName) {
    return 'Vous avez partagé : $fileName';
  }

  @override
  String get importing => 'Importation…';

  @override
  String get import => 'Importer';

  @override
  String get importErrorFileUnreadable =>
      'Échec de l’importation. Le fichier n’a pas pu être lu.';

  @override
  String get importErrorInvalidBook =>
      'Échec de l’importation. Le fichier est endommagé, protégé ou n’est pas un EPUB.';

  @override
  String get importErrorNotSaved =>
      'Échec de l’importation. Le livre n’a pas pu être enregistré. Vérifiez qu’il reste de l’espace libre sur votre appareil.';

  @override
  String importErrorDuplicate(String title) {
    return '« $title » est déjà dans votre bibliothèque.';
  }

  @override
  String get shareErrorNotEpub =>
      'Seuls les fichiers EPUB peuvent être importés.';

  @override
  String shareErrorMultipleFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers ont été partagés.',
      one: '$count fichier a été partagé.',
    );
    return '$_temp0 Veuillez partager un seul fichier EPUB à la fois.';
  }

  @override
  String get shareErrorUnreadable => 'Le fichier partagé n’a pas pu être lu.';

  @override
  String get openErrorTitle => 'Impossible d’ouvrir ce livre';

  @override
  String get openErrorNotInLibrary =>
      'Le livre n’est pas dans la bibliothèque.';

  @override
  String get openErrorFileMissing =>
      'Le fichier de ce livre est introuvable. Retirez le livre et importez-le à nouveau.';

  @override
  String get openErrorUnreadable =>
      'Le fichier de ce livre n’a pas pu être lu. Il est peut-être endommagé.';

  @override
  String get startReading => 'Commencer la lecture';

  @override
  String get previousChapter => 'Chapitre précédent';

  @override
  String get nextChapter => 'Chapitre suivant';

  @override
  String backWords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Reculer de $count mots',
      one: 'Reculer de $count mot',
    );
    return '$_temp0';
  }

  @override
  String forwardWords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Avancer de $count mots',
      one: 'Avancer de $count mot',
    );
    return '$_temp0';
  }

  @override
  String get play => 'Lecture';

  @override
  String get tableOfContents => 'Table des matières';

  @override
  String get chapterLabel => 'Chapitre';

  @override
  String get bookLabel => 'Livre';

  @override
  String contentsPosition(int position, int count) {
    return '$position sur $count dans la table des matières';
  }

  @override
  String chapterMinutesLeft(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Encore $minutes minutes environ dans ce chapitre',
      one: 'Encore $minutes minute environ dans ce chapitre',
    );
    return '$_temp0';
  }

  @override
  String get chapterLastMinute => 'Encore moins d’une minute dans ce chapitre';

  @override
  String get chapterFinished => 'Chapitre terminé';

  @override
  String get chapterEmpty => 'Ce chapitre ne contient pas de texte';

  @override
  String percentValue(double value) {
    final intl.NumberFormat valueNumberFormat =
        intl.NumberFormat.percentPattern(localeName);
    final String valueString = valueNumberFormat.format(value);

    return '$valueString';
  }

  @override
  String get addBookmark => 'Ajouter un signet';

  @override
  String get viewBookmarks => 'Voir les signets';

  @override
  String get bookmarkCreated => 'Signet ajouté';

  @override
  String get bookmarks => 'Signets';

  @override
  String get bookmarksEmpty => 'Aucun signet';

  @override
  String get bookmarksEmptyHint =>
      'Ajoutez des signets pendant la lecture pour les retrouver ici';

  @override
  String bookmarkPosition(int chapter, int word) {
    return 'Chapitre $chapter, mot $word';
  }

  @override
  String get deleteBookmark => 'Supprimer le signet';

  @override
  String todayAt(String time) {
    return 'Aujourd’hui à $time';
  }

  @override
  String get yesterday => 'Hier';

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Il y a $count jours',
      one: 'Il y a $count jour',
    );
    return '$_temp0';
  }

  @override
  String get settings => 'Paramètres';

  @override
  String get sectionReadingSpeed => 'Vitesse de lecture';

  @override
  String get sectionAppearance => 'Apparence';

  @override
  String get sectionAdvanced => 'Avancé';

  @override
  String get sectionReset => 'Réinitialisation';

  @override
  String get sectionAbout => 'À propos';

  @override
  String get defaultWpm => 'Vitesse par défaut';

  @override
  String wordsPerMinute(int count) {
    return '$count mots par minute';
  }

  @override
  String get theme => 'Thème';

  @override
  String get optionSystem => 'Système';

  @override
  String get themeLight => 'Clair';

  @override
  String get themeDark => 'Sombre';

  @override
  String get fontSize => 'Taille de police';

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
  String get fontFamily => 'Police';

  @override
  String get fontSerif => 'Avec empattement';

  @override
  String get fontSansSerif => 'Sans empattement';

  @override
  String get fontMonospace => 'Chasse fixe';

  @override
  String get pauseMultipliers => 'Multiplicateurs de pause';

  @override
  String get pauseComma => 'Virgule';

  @override
  String get pausePeriod => 'Point';

  @override
  String get pauseQuestionMark => 'Point d’interrogation';

  @override
  String get pauseExclamation => 'Point d’exclamation';

  @override
  String get pauseSemicolon => 'Point-virgule';

  @override
  String get pauseColon => 'Deux-points';

  @override
  String get pauseParagraph => 'Paragraphe';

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
  String get autoResume => 'Reprise automatique';

  @override
  String get autoResumeHint =>
      'Reprendre la lecture au retour dans l’application';

  @override
  String get screenOrientation => 'Orientation de l’écran';

  @override
  String get orientationPortrait => 'Portrait';

  @override
  String get orientationLandscape => 'Paysage';

  @override
  String get keepScreenAwake => 'Garder l’écran allumé';

  @override
  String get keepScreenAwakeHint =>
      'Empêcher la mise en veille de l’écran pendant la lecture';

  @override
  String get resetToDefaults => 'Réinitialiser les paramètres';

  @override
  String get resetToDefaultsHint =>
      'Rétablir les valeurs par défaut de tous les paramètres';

  @override
  String get resetAllSettings => 'Réinitialiser tous les paramètres';

  @override
  String get resetWarning =>
      'Les valeurs par défaut de tous les paramètres seront rétablies. Cette action est irréversible.';

  @override
  String get reset => 'Réinitialiser';

  @override
  String get settingsReset => 'Paramètres réinitialisés';

  @override
  String get aboutMonoWord => 'À propos de MonoWord';

  @override
  String get aboutMonoWordHint =>
      'Informations sur l’application et licences open source';

  @override
  String version(String version) {
    return 'Version $version';
  }

  @override
  String get aboutThisApp => 'À propos de cette application';

  @override
  String get appDescription =>
      'MonoWord est une application soignée de lecture rapide RSVP (présentation visuelle sérielle rapide), conçue pour fonctionner hors ligne et compatible avec le format EPUB.';

  @override
  String get privacy => 'Confidentialité';

  @override
  String get privacySummary =>
      'MonoWord ne collecte aucune donnée et fonctionne hors ligne.';

  @override
  String get readPrivacyPolicy => 'Lire la politique de confidentialité';

  @override
  String get privacyPolicy => 'Politique de confidentialité';

  @override
  String get copyright => 'Droits d’auteur';

  @override
  String get independentDeveloper => 'Développeur indépendant';

  @override
  String get license => 'Licence';

  @override
  String get openSourceLicenses => 'Licences open source';

  @override
  String get openSourceLicensesHint =>
      'Ce logiciel utilise des composants open source tiers. Consultez les licences ci-dessous pour plus de détails.';

  @override
  String get viewOpenSourceLicenses => 'Voir les licences open source';
}
