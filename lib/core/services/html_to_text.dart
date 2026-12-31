import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;

/// Elements whose text is never part of the reading flow.
///
/// `rt` and `rp` hold ruby pronunciation glosses, which would otherwise be
/// shown as if they were part of the annotated word.
const _skippedElements = {'head', 'script', 'style', 'title', 'rt', 'rp'};

const _blockElements = {
  'address', 'article', 'aside', 'blockquote', 'dd', 'div', 'dl', 'dt', //
  'figcaption', 'figure', 'footer', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6',
  'header', 'hr', 'li', 'main', 'nav', 'ol', 'p', 'pre', 'section', 'table',
  'tr', 'ul',
};

/// XHTML allows `<title/>`, but an HTML parser treats it as an unclosed tag
/// and swallows the rest of the document as its text.
final _selfClosedRawText = RegExp(
  r'<(title|script|style|textarea|iframe|noscript)\b[^>]*/>',
  caseSensitive: false,
);

final _whitespace = RegExp(r'\s+');

/// Converts chapter HTML to plain text for tokenization.
///
/// Paragraphs and other block elements are separated by a blank line, which is
/// what the tokenizers use to detect the start of a paragraph.
String htmlToText(String html) {
  if (html.isEmpty) return '';

  final document = html_parser.parse(html.replaceAll(_selfClosedRawText, ''));
  final buffer = StringBuffer();
  _write(document, buffer);

  return buffer
      .toString()
      .split('\n\n')
      .map(_normalizeLines)
      .where((paragraph) => paragraph.isNotEmpty)
      .join('\n\n');
}

void _write(Node node, StringBuffer out) {
  if (node is Text) {
    out.write(node.data.replaceAll(_whitespace, ' '));
    return;
  }

  final name = node is Element ? node.localName : null;
  if (_skippedElements.contains(name)) return;
  if (name == 'br') {
    out.write('\n');
    return;
  }

  final isBlock = _blockElements.contains(name);
  if (isBlock) out.write('\n\n');
  for (final child in node.nodes) {
    _write(child, out);
  }
  if (isBlock) out.write('\n\n');
  // Table cells sit side by side but are separate words.
  if (name == 'td' || name == 'th') out.write(' ');
}

String _normalizeLines(String paragraph) => paragraph
    .split('\n')
    .map((line) => line.replaceAll(_whitespace, ' ').trim())
    .where((line) => line.isNotEmpty)
    .join('\n');
