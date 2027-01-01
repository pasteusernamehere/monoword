import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';
import '../application/share_import_controller.dart';
import 'import_error_text.dart';
import 'share_import_dialog.dart';

/// Shows the import dialog, or an error, when a file is shared into the app.
///
/// It sits above the navigator, so it reaches the navigator and messenger
/// through their keys.
class ShareImportListener extends ConsumerStatefulWidget {
  const ShareImportListener({
    super.key,
    required this.navigatorKey,
    required this.messengerKey,
    required this.child,
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final GlobalKey<ScaffoldMessengerState> messengerKey;
  final Widget child;

  @override
  ConsumerState<ShareImportListener> createState() =>
      _ShareImportListenerState();
}

class _ShareImportListenerState extends ConsumerState<ShareImportListener> {
  DialogRoute<void>? _dialog;

  @override
  void initState() {
    super.initState();
    ref.listenManual(shareImportControllerProvider, (_, _) {
      // The navigator does not exist yet when a share launches the app.
      WidgetsBinding.instance
        ..addPostFrameCallback((_) => _sync())
        ..scheduleFrame();
    });
  }

  void _sync() {
    if (!mounted) return;
    final state = ref.read(shareImportControllerProvider);
    final navigator = widget.navigatorKey.currentState;
    final error = state.error;

    if (state.pendingFile == null) {
      final dialog = _dialog;
      _dialog = null;
      if (dialog != null && dialog.isActive) navigator?.removeRoute(dialog);
      if (error != null) {
        widget.messengerKey.currentState
          ?..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(error.text(context.l10n))));
      }
    } else if (_dialog == null && navigator != null) {
      final dialog = DialogRoute<void>(
        context: navigator.context,
        barrierDismissible: false,
        builder: (_) => const ShareImportDialog(),
      );
      _dialog = dialog;
      navigator.push(dialog).then((_) {
        // Closed with the system back button rather than through the dialog.
        if (_dialog != dialog) return;
        _dialog = null;
        final controller = ref.read(shareImportControllerProvider.notifier);
        if (!ref.read(shareImportControllerProvider).isImporting) {
          controller.cancelImport();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
