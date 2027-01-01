// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get back => 'Atrás';

  @override
  String get cancel => 'Cancelar';

  @override
  String get close => 'Cerrar';

  @override
  String get backToLibrary => 'Volver a la biblioteca';

  @override
  String get unknownTitle => 'Título desconocido';

  @override
  String get unknownAuthor => 'Autor desconocido';

  @override
  String chapterNumber(int number) {
    return 'Capítulo $number';
  }

  @override
  String get library => 'Biblioteca';

  @override
  String get importBook => 'Importar libro';

  @override
  String get libraryLoadError => 'Error al cargar la biblioteca';

  @override
  String get libraryLoadErrorHint =>
      'No se han podido leer tus libros. Cierra la aplicación y vuelve a abrirla.';

  @override
  String get libraryEmpty => 'Tu biblioteca está vacía';

  @override
  String get libraryEmptyHint => 'Importa un EPUB para empezar';

  @override
  String get readingProgress => 'Progreso de lectura';

  @override
  String get removeFromLibrary => 'Quitar de la biblioteca';

  @override
  String get removeBook => 'Quitar libro';

  @override
  String removeBookQuestion(String title) {
    return '¿Seguro que quieres quitar «$title» de tu biblioteca?';
  }

  @override
  String get remove => 'Quitar';

  @override
  String get importBookQuestion => '¿Importar libro?';

  @override
  String sharedFile(String fileName) {
    return 'Has compartido: $fileName';
  }

  @override
  String get importing => 'Importando…';

  @override
  String get import => 'Importar';

  @override
  String get importErrorFileUnreadable =>
      'Error al importar. No se ha podido leer el archivo.';

  @override
  String get importErrorInvalidBook =>
      'Error al importar. El archivo está dañado, está protegido o no es un EPUB.';

  @override
  String get importErrorNotSaved =>
      'Error al importar. No se ha podido guardar el libro. Comprueba que haya espacio libre en tu dispositivo.';

  @override
  String importErrorDuplicate(String title) {
    return '«$title» ya está en tu biblioteca.';
  }

  @override
  String get shareErrorNotEpub => 'Solo se pueden importar archivos EPUB.';

  @override
  String shareErrorMultipleFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se han compartido $count archivos.',
      one: 'Se ha compartido $count archivo.',
    );
    return '$_temp0 Comparte los archivos EPUB de uno en uno.';
  }

  @override
  String get shareErrorUnreadable =>
      'No se ha podido leer el archivo compartido.';

  @override
  String get openErrorTitle => 'No se ha podido abrir este libro';

  @override
  String get openErrorNotInLibrary => 'El libro no está en la biblioteca.';

  @override
  String get openErrorFileMissing =>
      'Falta el archivo de este libro. Quita el libro y vuelve a importarlo.';

  @override
  String get openErrorUnreadable =>
      'No se ha podido leer el archivo de este libro. Puede que esté dañado.';

  @override
  String get startReading => 'Empezar a leer';

  @override
  String get previousChapter => 'Capítulo anterior';

  @override
  String get nextChapter => 'Capítulo siguiente';

  @override
  String backWords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Retroceder $count palabras',
      one: 'Retroceder $count palabra',
    );
    return '$_temp0';
  }

  @override
  String forwardWords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Avanzar $count palabras',
      one: 'Avanzar $count palabra',
    );
    return '$_temp0';
  }

  @override
  String get play => 'Reproducir';

  @override
  String get tableOfContents => 'Índice';

  @override
  String get chapterLabel => 'Capítulo';

  @override
  String get bookLabel => 'Libro';

  @override
  String contentsPosition(int position, int count) {
    return '$position de $count en el índice';
  }

  @override
  String chapterMinutesLeft(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Quedan aproximadamente $minutes minutos de este capítulo',
      one: 'Queda aproximadamente $minutes minuto de este capítulo',
    );
    return '$_temp0';
  }

  @override
  String get chapterLastMinute => 'Queda menos de un minuto de este capítulo';

  @override
  String get chapterFinished => 'Capítulo terminado';

  @override
  String get chapterEmpty => 'Este capítulo no tiene texto';

  @override
  String percentValue(double value) {
    final intl.NumberFormat valueNumberFormat =
        intl.NumberFormat.percentPattern(localeName);
    final String valueString = valueNumberFormat.format(value);

    return '$valueString';
  }

  @override
  String get addBookmark => 'Añadir marcador';

  @override
  String get viewBookmarks => 'Ver marcadores';

  @override
  String get bookmarkCreated => 'Marcador añadido';

  @override
  String get bookmarks => 'Marcadores';

  @override
  String get bookmarksEmpty => 'Aún no hay marcadores';

  @override
  String get bookmarksEmptyHint =>
      'Añade marcadores mientras lees para guardarlos aquí';

  @override
  String bookmarkPosition(int chapter, int word) {
    return 'Capítulo $chapter, palabra $word';
  }

  @override
  String get deleteBookmark => 'Eliminar marcador';

  @override
  String todayAt(String time) {
    return 'Hoy, $time';
  }

  @override
  String get yesterday => 'Ayer';

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hace $count días',
      one: 'Hace $count día',
    );
    return '$_temp0';
  }

  @override
  String get settings => 'Ajustes';

  @override
  String get sectionReadingSpeed => 'Velocidad de lectura';

  @override
  String get sectionAppearance => 'Apariencia';

  @override
  String get sectionAdvanced => 'Avanzado';

  @override
  String get sectionReset => 'Restablecer';

  @override
  String get sectionAbout => 'Acerca de';

  @override
  String get defaultWpm => 'Velocidad predeterminada';

  @override
  String wordsPerMinute(int count) {
    return '$count palabras por minuto';
  }

  @override
  String get theme => 'Tema';

  @override
  String get optionSystem => 'Sistema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Oscuro';

  @override
  String get fontSize => 'Tamaño de letra';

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
  String get fontFamily => 'Tipo de letra';

  @override
  String get fontSerif => 'Con serifa';

  @override
  String get fontSansSerif => 'Sin serifa';

  @override
  String get fontMonospace => 'Monoespaciada';

  @override
  String get pauseMultipliers => 'Multiplicadores de pausa';

  @override
  String get pauseComma => 'Coma';

  @override
  String get pausePeriod => 'Punto';

  @override
  String get pauseQuestionMark => 'Signo de interrogación';

  @override
  String get pauseExclamation => 'Signo de exclamación';

  @override
  String get pauseSemicolon => 'Punto y coma';

  @override
  String get pauseColon => 'Dos puntos';

  @override
  String get pauseParagraph => 'Párrafo';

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
  String get autoResume => 'Reanudación automática';

  @override
  String get autoResumeHint => 'Reanudar la lectura al volver a la aplicación';

  @override
  String get screenOrientation => 'Orientación de la pantalla';

  @override
  String get orientationPortrait => 'Vertical';

  @override
  String get orientationLandscape => 'Horizontal';

  @override
  String get keepScreenAwake => 'Mantener la pantalla encendida';

  @override
  String get keepScreenAwakeHint =>
      'Evitar que la pantalla se apague durante la lectura';

  @override
  String get resetToDefaults => 'Restablecer ajustes';

  @override
  String get resetToDefaultsHint =>
      'Devolver todos los ajustes a sus valores predeterminados';

  @override
  String get resetAllSettings => 'Restablecer todos los ajustes';

  @override
  String get resetWarning =>
      'Todos los ajustes volverán a sus valores predeterminados. Esta acción no se puede deshacer.';

  @override
  String get reset => 'Restablecer';

  @override
  String get settingsReset => 'Ajustes restablecidos';

  @override
  String get aboutMonoWord => 'Acerca de MonoWord';

  @override
  String get aboutMonoWordHint =>
      'Información de la aplicación y licencias de código abierto';

  @override
  String version(String version) {
    return 'Versión $version';
  }

  @override
  String get aboutThisApp => 'Acerca de esta aplicación';

  @override
  String get appDescription =>
      'MonoWord es una cuidada aplicación de lectura rápida RSVP (presentación visual serial rápida), pensada para funcionar sin conexión y compatible con EPUB.';

  @override
  String get privacy => 'Privacidad';

  @override
  String get privacySummary =>
      'MonoWord no recopila datos y funciona sin conexión.';

  @override
  String get readPrivacyPolicy => 'Leer la política de privacidad';

  @override
  String get privacyPolicy => 'Política de privacidad';

  @override
  String get copyright => 'Derechos de autor';

  @override
  String get independentDeveloper => 'Desarrollador independiente';

  @override
  String get license => 'Licencia';

  @override
  String get openSourceLicenses => 'Licencias de código abierto';

  @override
  String get openSourceLicensesHint =>
      'Este software utiliza componentes de código abierto de terceros. Consulta las licencias a continuación para más información.';

  @override
  String get viewOpenSourceLicenses => 'Ver licencias de código abierto';
}
