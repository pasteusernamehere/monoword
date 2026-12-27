#!/usr/bin/env python3
"""Generate multilingual EPUB test fixtures for RSVP Reader.

Creates small, public-domain-content EPUBs covering each supported language's
punctuation conventions, segmentation needs, and character sets. All content
is original text written for testing (no copyrighted material).

Outputs to test/fixtures/epubs/:
  - multilingual_en.epub  (English: contractions, abbreviations, quotes)
  - multilingual_fr.epub  (French: guillemets, spacing, accents)
  - multilingual_es.epub  (Spanish: opening marks ¿¡, accents)
  - multilingual_de.epub  (German: „ ", umlauts, ß, compounds)
  - multilingual_it.epub  (Italian: accents, apostrophes)
  - multilingual_pt.epub  (Portuguese: accents, ç, ã, õ)
  - multilingual_ja.epub  (Japanese: 。、「」『』（）full-width)
  - multilingual_zh.epub  (Chinese: 。，、？！full-width quotes)
  - multilingual_ar.epub  (Arabic: ،؛؟ RTL text)
  - multilingual_hi.epub  (Hindi: danda ।॥ Devanagari)
  - multilingual_th.epub  (Thai: no-space segmentation)
  - multilingual_mixed.epub (mixed-language document)
"""

import zipfile
import os
import html

OUTPUT_DIR = os.path.join(os.path.dirname(__file__), '..', 'test', 'fixtures', 'epubs')

# Container template
CONTAINER_XML = '''<?xml version="1.0"?>
<container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">
  <rootfiles>
    <rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/>
  </rootfiles>
</container>
'''

CONTENT_OPF_TEMPLATE = '''<?xml version="1.0" encoding="UTF-8"?>
<package xmlns="http://www.idpf.org/2007/opf" unique-identifier="uid" version="2.0">
  <metadata xmlns:dc="http://purl.org/dc/elements/1.1/" xmlns:opf="http://www.idpf.org/2007/opf">
    <dc:title>{title}</dc:title>
    <dc:language>{lang}</dc:language>
    <dc:identifier id="uid">test-multilingual-{slug}</dc:identifier>
    <meta name="cover" content="cover"/>
  </metadata>
  <manifest>
    <item id="ncx" href="toc.ncx" media-type="application/x-dtbncx+xml"/>
    <item id="nav" href="nav.xhtml" media-type="application/xhtml+xml" properties="nav"/>
    <item id="css" href="style.css" media-type="text/css"/>
    <item id="cover" href="cover.xhtml" media-type="application/xhtml+xml"/>
{chapter_items}
  </manifest>
  <spine toc="ncx">
    <itemref idref="cover"/>
{chapter_refs}
  </spine>
</package>
'''

NCX_TEMPLATE = '''<?xml version="1.0" encoding="UTF-8"?>
<ncx xmlns="http://www.daisy.org/z3986/2005/ncx/" version="2005-1">
  <head>
    <meta name="dtb:uid" content="test-multilingual-{slug}"/>
    <meta name="dtb:depth" content="1"/>
    <meta name="dtb:totalPageCount" content="0"/>
    <meta name="dtb:maxPageNumber" content="0"/>
  </head>
  <docTitle>
    <text>{title}</text>
  </docTitle>
  <navMap>
{nav_points}
  </navMap>
</ncx>
'''

NCX_NAV_POINT_TEMPLATE = '''    <navPoint id="navpoint-{index}" playOrder="{order}">
      <navLabel>
        <text>{title}</text>
      </navLabel>
      <content src="{href}"/>
    </navPoint>'''

NAV_XHTML_TEMPLATE = '''<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE html>
<html xmlns="http://www.w3.org/1999/xhtml" xmlns:epub="http://www.idpf.org/2007/ops" xml:lang="{lang}" lang="{lang}">
<head><title>{title}</title></head>
<body>
  <nav epub:type="toc" id="toc">
    <h1>Table of Contents</h1>
    <ol>
{toc_items}
    </ol>
  </nav>
</body>
</html>
'''

CHAPTER_XHTML_TEMPLATE = '''<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE html>
<html xmlns="http://www.w3.org/1999/xhtml" xml:lang="{lang}" lang="{lang}">
<head>
  <title>{title}</title>
  <link rel="stylesheet" type="text/css" href="style.css"/>
</head>
<body{dir_attr}>
  <h1>{title}</h1>
{body_paragraphs}
</body>
</html>
'''

COVER_XHTML = '''<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE html>
<html xmlns="http://www.w3.org/1999/xhtml" xml:lang="en" lang="en">
<head><title>Cover</title></head>
<body>
  <h1>Multilingual Test Fixture</h1>
  <p>Generated test content for RSVP Reader unicode/multilingual testing.</p>
</body>
</html>
'''

STYLE_CSS = '''body { font-family: sans-serif; margin: 1em; }
h1 { font-size: 1.5em; }
p { margin: 0.5em 0; line-height: 1.6; }
'''


def make_chapter_items(chapters):
    items = []
    for i, ch in enumerate(chapters):
        items.append(
            f'    <item id="ch{i}" href="{ch["file"]}" media-type="application/xhtml+xml"/>'
        )
    return '\n'.join(items)


def make_chapter_refs(chapters):
    refs = []
    for i in range(len(chapters)):
        refs.append(f'    <itemref idref="ch{i}"/>')
    return '\n'.join(refs)


def make_toc_items(chapters):
    items = []
    for i, ch in enumerate(chapters):
        items.append(f'      <li><a href="{ch["file"]}">{html.escape(ch["title"])}</a></li>')
    return '\n'.join(items)


def make_body_paragraphs(paragraphs, lang, rtl=False):
    dir_attr = ' dir="rtl"' if rtl else ''
    paras = []
    for p in paragraphs:
        paras.append(f'  <p>{html.escape(p)}</p>')
    return '\n'.join(paras), dir_attr


def make_ncx_nav_points(chapters):
    points = []
    for i, ch in enumerate(chapters):
        points.append(NCX_NAV_POINT_TEMPLATE.format(
            index=i + 1,
            order=i + 2,  # playOrder starts at 1; cover is 1
            title=html.escape(ch['title']),
            href=ch['file'],
        ))
    return '\n'.join(points)


def build_epub(slug, title, lang, chapters, rtl=False):
    """Build an EPUB file and write it to the output directory."""
    out_path = os.path.join(OUTPUT_DIR, f'multilingual_{slug}.epub')

    # Prepare chapter files
    chapter_files = {}
    for i, ch in enumerate(chapters):
        body, dir_attr = make_body_paragraphs(ch['paragraphs'], lang, rtl=rtl or ch.get('rtl', False))
        xhtml = CHAPTER_XHTML_TEMPLATE.format(
            lang=ch.get('lang', lang),
            title=html.escape(ch['title']),
            body_paragraphs=body,
            dir_attr=dir_attr,
        )
        chapter_files[ch['file']] = xhtml

    # Build OPF
    opf = CONTENT_OPF_TEMPLATE.format(
        title=html.escape(title),
        lang=lang,
        slug=slug,
        chapter_items=make_chapter_items(chapters),
        chapter_refs=make_chapter_refs(chapters),
    )

    # Build NCX (EPUB 2 table of contents)
    ncx = NCX_TEMPLATE.format(
        slug=slug,
        title=html.escape(title),
        nav_points=make_ncx_nav_points(chapters),
    )

    # Build NAV (EPUB 3 navigation document)
    nav = NAV_XHTML_TEMPLATE.format(
        lang=lang,
        title=html.escape(title),
        toc_items=make_toc_items(chapters),
    )

    # Write ZIP (EPUB format)
    os.makedirs(OUTPUT_DIR, exist_ok=True)
    with zipfile.ZipFile(out_path, 'w', zipfile.ZIP_DEFLATED) as zf:
        # mimetype must be first and uncompressed
        zf.writestr('mimetype', 'application/epub+zip', compress_type=zipfile.ZIP_STORED)
        zf.writestr('META-INF/container.xml', CONTAINER_XML)
        zf.writestr('OEBPS/content.opf', opf)
        zf.writestr('OEBPS/toc.ncx', ncx)
        zf.writestr('OEBPS/nav.xhtml', nav)
        zf.writestr('OEBPS/style.css', STYLE_CSS)
        zf.writestr('OEBPS/cover.xhtml', COVER_XHTML)
        for filename, content in chapter_files.items():
            zf.writestr(f'OEBPS/{filename}', content)

    size = os.path.getsize(out_path)
    print(f'  Created {os.path.basename(out_path)} ({size} bytes, {len(chapters)} chapters)')
    return out_path


# =============================================================================
# Language-specific test content
# All text is original, written for testing purposes.
# =============================================================================

def english_chapters():
    return [
        {
            'file': 'chapter1.xhtml',
            'title': 'Standard Punctuation',
            'paragraphs': [
                'The quick brown fox jumps over the lazy dog.',
                'She said, "I will be there at five."',
                'He asked, "Are you coming?" and she replied, "Yes!"',
                'Wait; I need to check: the time, the date, and the place.',
                'Hello... is anyone there?',
            ],
        },
        {
            'file': 'chapter2.xhtml',
            'title': 'Contractions and Apostrophes',
            'paragraphs': [
                "Don't worry, it's not a problem. I've already handled it.",
                "They're going to the cinema; we're staying home.",
                "It's a beautiful day, isn't it? The children's toys are outside.",
                "Who's coming? Nobody knows. Someone left their umbrella here.",
                "The dog's collar was missing, so they couldn't identify it.",
            ],
        },
        {
            'file': 'chapter3.xhtml',
            'title': 'Abbreviations and Quotes',
            'paragraphs': [
                'Dr. Smith went to Washington. He met Mr. Johnson at 3 p.m.',
                'The "bestseller" was called "a masterpiece" by critics.',
                'She quoted Shakespeare: "To be, or not to be, that is the question."',
                'etc., etc. — the list goes on and on.',
                'He said he would "arrive late," but he showed up early.',
            ],
        },
    ]


def french_chapters():
    return [
        {
            'file': 'chapter1.xhtml',
            'title': 'Ponctuation française',
            'paragraphs': [
                'Bonjour ! Comment allez-vous ?',
                'Il a dit : « Bonjour ! » et elle a répondu : « Ça va bien, merci ! »',
                'Je ne sais pas : viendra-t-il ? Probablement pas ; il est occupé.',
                '« Où vas-tu ? » demanda-t-elle. « Au marché », répondit-il.',
                'Ceci est une phrase avec des accents : été, à, ç, è, ê, î, ô, ù, û, ü, œ.',
            ],
        },
        {
            'file': 'chapter2.xhtml',
            'title': 'Espaces insécables et guillemets',
            'paragraphs': [
                'Il a dit : « Je viendrai demain ! » sans faute.',
                '« Comment ça va ? » s\'est-elle exclamée avec surprise.',
                'Le café est prêt : vous pouvez entrer. Attendez ; je sors aussi.',
                '« N\'oubliez pas : le rendez-vous est à dix heures ! »',
                'Il fait chaud aujourd\'hui ; ouvrez la fenêtre, s\'il vous plaît !',
            ],
        },
    ]


def spanish_chapters():
    return [
        {
            'file': 'chapter1.xhtml',
            'title': 'Signos de interrogación y exclamación',
            'paragraphs': [
                '¿Cómo estás? Yo estoy muy bien, ¡gracias!',
                '¡Qué sorpresa! ¿No te acordabas de mí?',
                '¿Dónde vive tu amigo? ¿En Madrid o en Barcelona?',
                '¡No lo puedo creer! ¿En serio? ¡Qué increíble!',
                'Señora, ¿tiene usted un momento? Necesito hablar con usted.',
            ],
        },
        {
            'file': 'chapter2.xhtml',
            'title': 'Acentos y caracteres',
            'paragraphs': [
                'El niño comió manzanas en el jardín. ¿Estaban ricas?',
                '¡Qué día tan hermoso! El sol brilla; los pájaros cantan.',
                'Mañana, quizá llueva. Si no llueve, iremos a la playa.',
                'Él también puede hacerlo: ya lo ha demostrado varias veces.',
                '¿Por qué no vienes? ¡Será divertido! Trae a tu familia, ó no.',
            ],
        },
    ]


def german_chapters():
    return [
        {
            'file': 'chapter1.xhtml',
            'title': 'Satzzeichen und Anführungszeichen',
            'paragraphs': [
                'Er sagte: „Ich komme später.“ Sie antwortete: „Das ist in Ordnung."',
                '„Wie geht es dir?“ fragte sie. „Sehr gut, danke!“',
                'Wir gehen ins Kino;之后 wir essen. Hast du Lust?',
                'Die Straße ist lang: sehr lang, wirklich sehr lang!',
                '„Warum nicht?“, dachte er. „Es macht nichts.“',
            ],
        },
        {
            'file': 'chapter2.xhtml',
            'title': 'Umlaute und Komposita',
            'paragraphs': [
                'Die Straße ist eng, aber die Schönheit der Landschaft tröstet.',
                'Donaudampfschifffahrtsgesellschaftskapitän — ein langes Wort!',
                'Überall blühen die Blumen; im Garten wächst das Gras.',
                'Möchten Sie einen Kaffee? Ja, bitte! Ohne Zucker, danke.',
                'Die Größe des Hauses überrascht alle Besucher.',
            ],
        },
    ]


def italian_chapters():
    return [
        {
            'file': 'chapter1.xhtml',
            'title': 'Punteggiatura italiana',
            'paragraphs': [
                'Ciao! Come stai? Io sto bene, grazie!',
                'Ha detto: «Arriverò domani.» E lei ha risposto: «Va benissimo!»',
                'Non lo so: verrà? Probabilmente no; è occupato.',
                '«Dove vai?» chiese. «Al mercato», rispose lui.',
                'Questa è una frase con accenti: è, à, è, ì, ò, ù.',
            ],
        },
        {
            'file': 'chapter2.xhtml',
            'title': 'Apostrofi e accenti',
            "paragraphs": [
                "Com'è bello oggi! Il sole splende; gli uccelli cantano.",
                "L'ambiente è fantastico: c'è di tutto!",
                "Perché? Non lo so. Forse perché no.",
                "L'uomo mangia la mela; la donna beve il tè.",
                "C'è qualcosa per tutti: dolce, salato, piccante!",
            ],
        },
    ]


def portuguese_chapters():
    return [
        {
            'file': 'chapter1.xhtml',
            'title': 'Pontuação portuguesa',
            'paragraphs': [
                'Olá! Como vai? Eu estou bem, obrigado!',
                'Ele disse: «Vou chegar amanhã.» E ela respondeu: «Ótimo!»',
                'Não sei: ele virá? Provavelmente não; está ocupado.',
                '«Onde você vai?» perguntou. «Ao mercado», respondeu ele.',
                'Esta é uma frase com acentos: ç, ã, õ, á, é, í, ó, ú.',
            ],
        },
        {
            'file': 'chapter2.xhtml',
            'title': 'Apostrofes e acentuação',
            'paragraphs': [
                'São Paulo é uma cidade grande; ação e reação são importantes.',
                'Você pode vir amanhã? Ótimo! Traga sua família, por favor.',
                'O avião voa alto: as nuvens estão perto!',
                'Está chovendo; talvez cancelem o piquenique.',
                'O menino comeu maçãs no jardim. Estavam doces?',
            ],
        },
    ]


def japanese_chapters():
    return [
        {
            'file': 'chapter1.xhtml',
            'title': '句読点と引用符',
            'paragraphs': [
                'こんにちは！お元気ですか？私は元気です、ありがとう！',
                '彼は言いました：「明日来ます。」彼女は答えました：「いいですね！」',
                '「どこ行くの？」と尋ねた。「市場へ」と答えた。',
                'これはテストです。日本語は spaces なしで書きます。',
                '全角句読点：。、？！（）「」『』',
            ],
        },
        {
            'file': 'chapter2.xhtml',
            'title': '分かち書きなしテキスト',
            'paragraphs': [
                '日本語のテキストです。スペースなしで単語を区切ります。',
                '「日本語」は面白いです。漢字とひらがなとカタカナを使います。',
                '今日は天気です。明日は雨かもしれません。',
                '『本』を読んでください。「映画」も楽しいですよ！',
                '（テスト）括弧も正しく認識されます。',
            ],
        },
    ]


def chinese_chapters():
    return [
        {
            'file': 'chapter1.xhtml',
            'title': '标点符号',
            'paragraphs': [
                '你好！你还好吗？我很好，谢谢！',
                '他说：「我明天来。」她回答：「太好了！」',
                '「你去哪儿？」问道。「去市场。」他回答。',
                '这是测试。中文没有空格分隔单词。',
                '全角标点：。，、？！（）「」',
            ],
        },
        {
            'file': 'chapter2.xhtml',
            'title': '中文分词',
            'paragraphs': [
                '我今天很高兴。天气很好，我们去公园吧！',
                '苹果，香蕉、橙子和葡萄都是水果。',
                '「这本书怎么样？」他问。「非常好！」她回答。',
                '机器学习是人工智能的一个分支；它很有用。',
                '（测试）括号内的内容也会被处理。',
            ],
        },
    ]


def arabic_chapters():
    return [
        {
            'file': 'chapter1.xhtml',
            'title': 'علامات الترقيم العربية',
            'rtl': True,
            'paragraphs': [
                'مرحبا! كيف حالك؟ أنا بخير، شكرا!',
                'قال: «سأأتي غدا.» وأجابت: «رائع!»',
                '«إلى أين تذهب؟» سألت. «إلى السوق»، أجاب.',
                'هذه تجربة. النص العربي يكتب من اليمين إلى اليسار.',
                'علامات الترقيم العربية: ، ؛ ؟',
            ],
        },
        {
            'file': 'chapter2.xhtml',
            'title': 'نص مختلط',
            'rtl': True,
            'paragraphs': [
                'مرحبا Python بالعالم! كيف حالك اليوم؟',
                'قال: «سأأتي غدا.» وهي أجابت: «ممتاز!»',
                'الرقم 123 في النص العربي يظهر بشكل صحيح.',
                '«أين المكتب؟» سأل. «هناك»، أشار بيده.',
                'هذه فقرة تحتوي على نص عربي وإنجليزي مختلط.',
            ],
        },
    ]


def hindi_chapters():
    return [
        {
            'file': 'chapter1.xhtml',
            'title': 'विराम चिह्न',
            'paragraphs': [
                'नमस्ते! आप कैसे हैं? मैं ठीक हूँ, धन्यवाद!',
                'उसने कहा: «मैं कल आऊँगा।» उसने उत्तर दिया: «बहुत अच्छा!»',
                '«तुम कहाँ जा रहे हो?» उसने पूछा। «बाज़ार», उसने उत्तर दिया।',
                'यह एक परीक्षण है। हिंदी में danda का प्रयोग होता है।',
                'डैंड: । डबल डैंड: ॥',
            ],
        },
        {
            'file': 'chapter2.xhtml',
            'title': 'देवनागरी पाठ',
            'paragraphs': [
                'आज मौसम अच्छा है। कल बारिश हो सकती है।',
                '«यह पुस्तक कैसी है?» उसने पूछा। «बहुत अच्छी!»',
                'भारत एक विशाल देश है; यहाँmany भाषाएँ बोली जाती हैं।',
                'वह विद्यालय जाता है; उसने अपना बस्ता लिया।',
                '（परीक्षण）कोष्ठक भी सही पहचाने जाते हैं。',
            ],
        },
    ]


def thai_chapters():
    return [
        {
            'file': 'chapter1.xhtml',
            'title': 'เครื่องหมายวรรคตอน',
            'paragraphs': [
                'สวัสดี! สบายดีไหม? ฉันสบายดี ขอบคุณ!',
                'เขาพูดว่า: «ฉันจะมาพรุ่งนี้» และเธอตอบว่า: « GREAT!»',
                '「ไปไหนมา?» เขาถาม. «ไปตลาด» เขาตอบ.',
                'นี่คือการทดสอบ. ภาษาไทยไม่มีช่องว่างระหว่างคำ.',
                'เครื่องหมาย: , . ? !',
            ],
        },
        {
            'file': 'chapter2.xhtml',
            'title': 'การตัดคำภาษาไทย',
            'paragraphs': [
                'สวัสดีครับผมชื่อสมชายยินดีที่ได้รู้จักครับ',
                'วันนี้อากาศดีมากperhapsฝนจะตกบ่ายนี้',
                'เขาไปตลาดเพราะต้องการซื้อผักและผลไม้สดๆ',
                'หนังสือเล่มนี้น่าสนใจมากฉันอ่านแล้วชอบมาก',
                'การตัดคำภาษาไทยต้องใช้ AI ช่วยเพราะไม่มีช่องว่าง',
            ],
        },
    ]


def mixed_chapters():
    return [
        {
            'file': 'chapter1.xhtml',
            'title': 'Mixed Language Document',
            'paragraphs': [
                'Hello world. Bonjour ! ¿Cómo estás? Guten Tag!',
                'He said « hello » and she replied ¡hola! — mixed quotes everywhere.',
                'The Japanese word 日本語 means "Japanese language". Chinese 你好 means hello.',
                'Arabic مرحبا and Hindi नमस्ते both mean welcome in their languages.',
                'Thai สวัสดี means hello too. Multilingual documents are fun!',
            ],
        },
        {
            'file': 'chapter2.xhtml',
            'title': 'Script Detection Test',
            'paragraphs': [
                'English, Français, Español, Deutsch, Italiano, Português.',
                '日本語、中文、한국어 — East Asian scripts without spaces (mostly).',
                'العربية، העברית — right-to-left scripts mixed with Latin: Python, Java.',
                'हिन्दी，ไทย，日本語 — Indic and Southeast Asian scripts together.',
                'One paragraph with all of them: café naïve résumé « » ¿ ¡ „ “ 。、？！،؛؟ ।॥',
            ],
        },
    ]


def main():
    print('Generating multilingual EPUB test fixtures...')
    print(f'Output directory: {os.path.abspath(OUTPUT_DIR)}\n')

    build_epub('en', 'English Test Fixture', 'en', english_chapters())
    build_epub('fr', 'French Test Fixture', 'fr', french_chapters())
    build_epub('es', 'Spanish Test Fixture', 'es', spanish_chapters())
    build_epub('de', 'German Test Fixture', 'de', german_chapters())
    build_epub('it', 'Italian Test Fixture', 'it', italian_chapters())
    build_epub('pt', 'Portuguese Test Fixture', 'pt', portuguese_chapters())
    build_epub('ja', 'Japanese Test Fixture', 'ja', japanese_chapters())
    build_epub('zh', 'Chinese Test Fixture', 'zh', chinese_chapters())
    build_epub('ar', 'Arabic Test Fixture', 'ar', arabic_chapters(), rtl=True)
    build_epub('hi', 'Hindi Test Fixture', 'hi', hindi_chapters())
    build_epub('th', 'Thai Test Fixture', 'th', thai_chapters())
    build_epub('mixed', 'Mixed Language Test Fixture', 'en', mixed_chapters())

    print('\nDone! All fixtures generated.')


if __name__ == '__main__':
    main()
