import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:monoword/l10n/l10n.dart';

void main() {
  final english = lookupAppLocalizations(const Locale('en'));

  test('books and chapters without a title get a stand-in', () {
    expect(english.bookTitle('Emma'), 'Emma');
    expect(english.bookTitle(''), 'Unknown Title');
    expect(english.bookTitle(null), 'Unknown Title');
    expect(english.chapterTitle('One', 4), 'One');
    expect(english.chapterTitle(null, 4), 'Chapter 5');
  });
}
