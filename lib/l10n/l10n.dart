import 'package:flutter/widgets.dart';

import 'app_localizations.dart';

export 'app_localizations.dart';

extension LocalizedContext on BuildContext {
  /// The app's text in the current language.
  AppLocalizations get l10n => AppLocalizations.of(this);
}

extension UntitledText on AppLocalizations {
  /// The [title] of a book, or a replacement if it has none.
  String bookTitle(String? title) =>
      title == null || title.isEmpty ? unknownTitle : title;

  /// The [title] of the chapter at [index], or a replacement if it has none.
  String chapterTitle(String? title, int index) =>
      title ?? chapterNumber(index + 1);
}

/// The first of the user's languages that the app has been translated into, or
/// else English.
///
/// Flutter's own choice drops the country, and with it the order of day and
/// month: British users would see American dates.
Locale resolveLocale(List<Locale>? preferred, Iterable<Locale> supported) {
  final languages = {for (final locale in supported) locale.languageCode};
  for (final locale in preferred ?? const <Locale>[]) {
    if (languages.contains(locale.languageCode)) return locale;
  }
  return const Locale('en');
}
