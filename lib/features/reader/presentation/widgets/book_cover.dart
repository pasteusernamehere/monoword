import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../../../l10n/l10n.dart';

/// The cover of a book that is opened for the first time.
class BookCover extends StatelessWidget {
  const BookCover({
    super.key,
    required this.image,
    required this.title,
    required this.onStart,
    required this.onBack,
  });

  final Uint8List image;
  final String title;
  final VoidCallback onStart;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surface = theme.colorScheme.surface;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          InteractiveViewer(
            child: Image.memory(
              image,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) =>
                  ColoredBox(color: theme.colorScheme.primaryContainer),
            ),
          ),

          // Keeps the title and the buttons readable on any picture, without
          // taking its touches.
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    surface.withValues(alpha: 0.3),
                    surface.withValues(alpha: 0),
                    surface.withValues(alpha: 0.9),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            minimum: const EdgeInsets.all(8),
            child: Column(
              children: [
                Align(
                  alignment: AlignmentDirectional.topStart,
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: onBack,
                    tooltip: context.l10n.backToLibrary,
                    style: IconButton.styleFrom(
                      foregroundColor: theme.colorScheme.onSurface,
                      backgroundColor: surface.withValues(alpha: 0.5),
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  title,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: onStart,
                  icon: const Icon(Icons.play_arrow),
                  label: Text(context.l10n.startReading),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
