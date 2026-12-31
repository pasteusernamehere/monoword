import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';
import '../application/share_import_controller.dart';
import 'import_error_text.dart';

/// Dialog shown when user shares an EPUB file to MonoWord.
class ShareImportDialog extends ConsumerWidget {
  const ShareImportDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = ref.watch(shareImportControllerProvider);
    final controller = ref.read(shareImportControllerProvider.notifier);

    final fileName = state.pendingFile?.name;
    if (fileName == null) return const SizedBox.shrink();

    return AlertDialog(
      title: Text(l10n.importBookQuestion),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.sharedFile(fileName)),
          const SizedBox(height: 8),
          if (state.isImporting) ...[
            const LinearProgressIndicator(),
            const SizedBox(height: 8),
            Text(l10n.importing),
          ],
          if (state.error case final error?) ...[
            const SizedBox(height: 8),
            Text(
              error.text(l10n),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: state.isImporting ? null : () => controller.cancelImport(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: state.isImporting ? null : () => controller.confirmImport(),
          child: Text(l10n.import),
        ),
      ],
    );
  }
}
