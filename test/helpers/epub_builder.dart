import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

/// A one-pixel PNG.
final pixelPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGA'
  'hKmMIQAAAABJRU5ErkJggg==',
);

/// Builds an EPUB in memory, so that tests need no files and also run on a
/// device.
///
/// [chapters] maps chapter titles to the HTML inside `<body>`.
Uint8List buildEpub({
  String title = 'Test Book',
  String author = 'Test Author',
  String language = 'en',
  Uint8List? cover,
  required Map<String, String> chapters,
}) {
  final archive = Archive();
  void add(String name, List<int> bytes) =>
      archive.addFile(ArchiveFile(name, bytes.length, bytes));
  void addText(String name, String text) => add(name, utf8.encode(text));

  final indexes = List.generate(chapters.length, (i) => i);
  addText('mimetype', 'application/epub+zip');
  addText('META-INF/container.xml', '''
<?xml version="1.0"?>
<container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">
<rootfiles><rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/></rootfiles>
</container>''');
  addText('OEBPS/content.opf', '''
<?xml version="1.0"?>
<package xmlns="http://www.idpf.org/2007/opf" version="2.0" unique-identifier="id">
<metadata xmlns:dc="http://purl.org/dc/elements/1.1/">
<dc:title>$title</dc:title><dc:creator>$author</dc:creator>
<dc:language>$language</dc:language><dc:identifier id="id">test</dc:identifier>
</metadata>
<manifest>
<item id="ncx" href="toc.ncx" media-type="application/x-dtbncx+xml"/>
${cover == null ? '' : '<item id="cover" href="cover.png" media-type="image/png"/>'}
${indexes.map((i) => '<item id="c$i" href="c$i.xhtml" media-type="application/xhtml+xml"/>').join('\n')}
</manifest>
<spine toc="ncx">${indexes.map((i) => '<itemref idref="c$i"/>').join()}</spine>
</package>''');
  addText('OEBPS/toc.ncx', '''
<?xml version="1.0"?>
<ncx xmlns="http://www.daisy.org/z3986/2005/ncx/" version="2005-1">
<head><meta name="dtb:uid" content="test"/></head>
<docTitle><text>$title</text></docTitle>
<navMap>${[
    for (final (i, name) in chapters.keys.indexed)
      '<navPoint id="n$i" playOrder="${i + 1}"><navLabel><text>$name</text>'
          '</navLabel><content src="c$i.xhtml"/></navPoint>',
  ].join('\n')}</navMap>
</ncx>''');
  for (final (i, body) in chapters.values.indexed) {
    addText('OEBPS/c$i.xhtml', '''
<?xml version="1.0" encoding="UTF-8"?>
<html xmlns="http://www.w3.org/1999/xhtml"><head><title>ignored</title></head>
<body>$body</body></html>''');
  }
  if (cover != null) add('OEBPS/cover.png', cover);

  return Uint8List.fromList(ZipEncoder().encode(archive));
}
