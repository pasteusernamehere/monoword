import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:monoword/l10n/l10n.dart';

void main() {
  final english = lookupAppLocalizations(const Locale('en'));
  final languages = {
    for (final locale in AppLocalizations.supportedLocales) locale.languageCode,
  };

  test('books and chapters without a title get a stand-in', () {
    expect(english.bookTitle('Emma'), 'Emma');
    expect(english.bookTitle(''), 'Unknown Title');
    expect(english.bookTitle(null), 'Unknown Title');
    expect(english.chapterTitle('One', 4), 'One');
    expect(english.chapterTitle(null, 4), 'Chapter 5');
  });

  test('the first translated language is used, with its country', () {
    Locale resolve(List<Locale>? preferred) =>
        resolveLocale(preferred, AppLocalizations.supportedLocales);

    const swissFrench = Locale('fr', 'CH');
    expect(resolve(const [Locale('ja'), swissFrench]), swissFrench);
    expect(resolve(const [Locale('en', 'GB')]), const Locale('en', 'GB'));
    expect(resolve(const [Locale('ja')]), const Locale('en'));
    expect(resolve(null), const Locale('en'));
  });

  test('every language has every message, with the same placeholders', () {
    // Flutter only warns about a missing message, and shows it in English.
    Map<String, Set<String>> messages(String language) {
      final arb = jsonDecode(
        File('lib/l10n/app_$language.arb').readAsStringSync(),
      ) as Map<String, dynamic>;
      return {
        for (final MapEntry(:key, :value) in arb.entries)
          if (!key.startsWith('@'))
            key: {
              for (final match in RegExp(r'\{(\w+)[},]').allMatches('$value'))
                match[1]!,
            },
      };
    }

    expect(languages, {'en', 'de', 'es', 'fr'});
    for (final language in languages) {
      expect(messages(language), messages('en'), reason: language);
    }
  });

  test('Android and iOS offer the same languages', () {
    Set<String> listed(String path, String pattern) => {
          for (final match
              in RegExp(pattern).allMatches(File(path).readAsStringSync()))
            match[1]!,
        };

    expect(
      listed(
        'android/app/src/main/res/xml/locales_config.xml',
        'android:name="(.+?)"',
      ),
      languages,
    );
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    final list = RegExp(
      r'<key>CFBundleLocalizations</key>\s*<array>(.*?)</array>',
      dotAll: true,
    ).firstMatch(plist)![1]!;
    expect(
      {for (final m in RegExp('<string>(.+?)</string>').allMatches(list)) m[1]},
      languages,
    );
  });

  test('no widget contains text of its own', () {
    // Words straight in a Text or in a parameter that is shown or read aloud.
    final text = RegExp(
      r'''(?:\bText\(|\b(?:label|tooltip|title|subtitle|message|hintText|'''
      r'''labelText|semanticsLabel|semanticLabel):)\s*(?:const\s+)?'''
      r'''(?:Text\(\s*)?(['"])(?!MonoWord\1)[^'"]*[A-Za-z]''',
    );
    expect(text.hasMatch("const Text(\n  'Hello')"), isTrue);
    expect(text.hasMatch("tooltip: 'Back'"), isTrue);
    expect(text.hasMatch("title: 'MonoWord'"), isFalse);

    final found = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            !file.path.startsWith('lib/l10n/'))
          for (final match in text.allMatches(
            // Inserted values are not text; names are not translated.
            file
                .readAsStringSync()
                .replaceAll(RegExp(r'\$\{.*?\}|\$\w+'), '')
                .replaceAll(r'Scott Morton\n', ''),
          ))
            '${file.path}: ${match[0]}',
    ];
    expect(found, isEmpty);
  });
}
