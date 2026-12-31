import 'package:flutter_test/flutter_test.dart';
import 'package:monoword/core/services/html_to_text.dart';
import 'package:monoword/core/services/word_tokenizer.dart';

void main() {
  group('htmlToText', () {
    test('separates block elements with a blank line', () {
      expect(
        htmlToText('<body><h1>Title</h1><p>One two.</p><p>Three.</p></body>'),
        'Title\n\nOne two.\n\nThree.',
      );
    });

    test('collapses source line wrapping inside a paragraph', () {
      expect(htmlToText('<p>One\n   two\n\n three</p>'), 'One two three');
    });

    test('keeps words apart across line breaks but joined across inline tags',
        () {
      expect(htmlToText('<p>one<br/>two</p>'), 'one\ntwo');
      expect(htmlToText('<p><b>D</b>rop <i>cap</i>.</p>'), 'Drop cap.');
    });

    test('decodes named, decimal and hex entities', () {
      expect(
        htmlToText('<p>don&#8217;t&mdash;stop &#x201C;now&#x201D;&hellip;</p>'),
        'don’t—stop “now”…',
      );
      expect(htmlToText('<p>a&nbsp;b &amp;lt; c</p>'), 'a b &lt; c');
    });

    test('ignores head, scripts and styles', () {
      expect(
        htmlToText(
          '<?xml version="1.0"?><html><head><title>Nope</title></head>'
          '<body><style>p{}</style><script>var a;</script><p>Yes</p></body>',
        ),
        'Yes',
      );
    });

    test('survives XHTML self-closing title and script tags', () {
      expect(
        htmlToText(
          '<html><head><title/><script src="a.js"/></head>'
          '<body><p>Still here</p></body></html>',
        ),
        'Still here',
      );
    });

    test('drops ruby pronunciation glosses', () {
      expect(
        htmlToText('<p><ruby>漢<rp>(</rp><rt>かん</rt><rp>)</rp></ruby>字</p>'),
        '漢字',
      );
    });

    test('returns an empty string for empty input', () {
      expect(htmlToText(''), '');
      expect(htmlToText('<body> </body>'), '');
    });
  });

  test('only the first word of each later paragraph starts a paragraph', () {
    final words = WordTokenizer.tokenize(
      htmlToText('<p>One two.</p><p>Three four five.</p>'),
    );
    expect(
      words.where((w) => w.isParagraphStart).map((w) => w.text),
      ['Three'],
    );
  });
}
