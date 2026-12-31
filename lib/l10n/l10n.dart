import 'package:flutter/widgets.dart';

import 'app_localizations.dart';

export 'app_localizations.dart';

extension LocalizedContext on BuildContext {
  /// The app's text in the current language.
  AppLocalizations get l10n => AppLocalizations.of(this);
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
