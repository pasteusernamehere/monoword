import 'package:flutter_test/flutter_test.dart';
import 'package:monoword/core/i18n/language_detector.dart';

void main() {
  String detect(String text, {String? declared}) =>
      LanguageDetector.detect(text, declared: declared).locale;

  test('the script decides', () {
    expect(detect('An ordinary sentence.'), 'en');
    expect(detect('Pythonは楽しいですよね。'), 'ja');
    expect(detect('我今天很高兴。'), 'zh');
    expect(detect('مرحبا بالعالم'), 'ar');
    expect(detect('नमस्ते दुनिया'), 'hi');
    expect(detect('สวัสดีชาวโลก'), 'th');
  });

  test('the main script wins in a mixed text', () {
    expect(detect('The word ねこ means cat in Japanese.'), 'en');
    expect(detect('He wrote 你好 on the board.'), 'en');
    expect(detect('استخدم تطبيق Flutter لبناء التطبيقات'), 'ar');
  });

  test('the declared language decides between Latin scripts only', () {
    expect(detect('Bonjour', declared: 'fr'), 'fr');
    expect(detect('Olá', declared: 'pt-BR'), 'pt');
    expect(detect('Hallo', declared: 'DE_at'), 'de');
    expect(detect('Bonjour', declared: 'ja'), 'en');
    expect(detect('我今天很高兴。', declared: 'en'), 'zh');
  });

  test('anything unknown is read like English', () {
    expect(detect(''), 'en');
    expect(detect('Привет, мир', declared: 'ru'), 'en');
    expect(detect('안녕하세요 세계', declared: 'ko'), 'en');
  });
}
