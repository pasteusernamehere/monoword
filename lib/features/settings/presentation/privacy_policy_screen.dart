import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';

/// Shows the published privacy policy, which ships with the app because the
/// app cannot go online.
class PrivacyPolicyScreen extends StatefulWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  State<PrivacyPolicyScreen> createState() => _PrivacyPolicyScreenState();
}

class _PrivacyPolicyScreenState extends State<PrivacyPolicyScreen> {
  late Future<String> _policy;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _policy = _load(Localizations.localeOf(context).languageCode);
  }

  /// The policy in [language], or in English if it was not translated.
  Future<String> _load(String language) async {
    // A cached future would never complete in the next widget test.
    try {
      return await rootBundle.loadString(
        'docs/PRIVACY_POLICY.$language.md',
        cache: false,
      );
    } on FlutterError {
      return rootBundle.loadString('docs/PRIVACY_POLICY.md', cache: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.privacyPolicy),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
          tooltip: l10n.back,
        ),
      ),
      body: FutureBuilder(
        future: _policy,
        builder: (context, snapshot) => SelectionArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final paragraph in _paragraphs(snapshot.data ?? ''))
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text.rich(
                    _format(paragraph),
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// The paragraphs below the title, which the app bar already shows.
  Iterable<String> _paragraphs(String markdown) => markdown
      .split(RegExp(r'\n\s*\n'))
      .map((paragraph) => paragraph.trim().replaceAll('\n', ' '))
      .where((paragraph) => paragraph.isNotEmpty && !paragraph.startsWith('#'));

  /// Formats the Markdown that the policy uses: bold, italics and links.
  TextSpan _format(String paragraph) {
    // Written out, a link can be copied into a browser.
    final text = paragraph.replaceAllMapped(
      RegExp(r'\[(.+?)\]\((.+?)\)'),
      (link) => '${link[1]} (${link[2]})',
    );
    final spans = <TextSpan>[];
    text.splitMapJoin(
      RegExp(r'\*\*(.+?)\*\*|\*(.+?)\*'),
      onMatch: (mark) {
        spans.add(
          TextSpan(
            text: mark[1] ?? mark[2],
            style: mark[1] != null
                ? const TextStyle(fontWeight: FontWeight.bold)
                : const TextStyle(fontStyle: FontStyle.italic),
          ),
        );
        return '';
      },
      onNonMatch: (plain) {
        spans.add(TextSpan(text: plain));
        return '';
      },
    );
    return TextSpan(children: spans);
  }
}
