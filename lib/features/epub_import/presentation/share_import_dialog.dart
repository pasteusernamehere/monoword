import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../application/share_import_controller.dart';

/// Dialog shown when user shares an EPUB file to MonoWord.
class ShareImportDialog extends ConsumerWidget {
  const ShareImportDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(shareImportControllerProvider);
    final controller = ref.read(shareImportControllerProvider.notifier);

    if (!state.showConfirmationDialog || state.pendingFile == null) {
      return const SizedBox.shrink();
    }

    final fileName = state.pendingFile!.name;

    return AlertDialog(
      title: const Text('Import Book?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('You shared: $fileName'),
          const SizedBox(height: 8),
          if (state.isImporting) ...[
            const LinearProgressIndicator(),
            const SizedBox(height: 8),
            const Text('Importing...'),
          ],
          if (state.error != null) ...[
            const SizedBox(height: 8),
            Text(
              state.error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: state.isImporting ? null : () => controller.cancelImport(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: state.isImporting ? null : () => controller.confirmImport(),
          child: const Text('Import'),
        ),
      ],
    );
  }
}