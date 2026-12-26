import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../settings/application/settings_controller.dart';
import '../application/epub_reader_controller.dart';
import 'orp_word_display.dart';
import 'playback_controls.dart';

/// Production RSVP reader screen that uses the EpubReaderController.
/// 
/// This screen displays EPUB content in RSVP mode with ORP (Optimal Recognition Point) highlighting.
class RsvpReaderScreen extends ConsumerStatefulWidget {
  const RsvpReaderScreen({super.key});

  @override
  ConsumerState<RsvpReaderScreen> createState() => _RsvpReaderScreenState();
}

class _RsvpReaderScreenState extends ConsumerState<RsvpReaderScreen> {
  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsControllerProvider);
    final readerState = ref.watch(epubReaderControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(readerState.book?.title ?? 'Reader'),
        actions: [
          IconButton(
            icon: const Icon(Icons.bookmark_border),
            onPressed: () {
              // TODO: Add bookmark in Task 2.5
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Bookmark feature coming soon')),
              );
            },
            tooltip: 'Add Bookmark',
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: OrpWordDisplay(
                word: _getCurrentWord(readerState),
                fontSize: settings.fontSize,
                fontFamily: settings.fontFamily,
                backgroundColor: _parseColor(settings.backgroundColor),
                textColor: _parseColor(settings.textColor),
                orpHighlightingEnabled: settings.orpHighlightingEnabled,
              ),
            ),
          ),
          PlaybackControls(
            isPlaying: readerState.isReading,
            currentWpm: settings.defaultWpm,
            onPlayPause: () {
              final controller = ref.read(epubReaderControllerProvider.notifier);
              if (readerState.isReading) {
                controller.pauseReading();
              } else {
                controller.startReading();
              }
            },
            onWpmChanged: (wpm) {
              // TODO: Update timing engine WPM
              ref.read(settingsControllerProvider.notifier).setDefaultWpm(wpm);
            },
            onPreviousChapter: () {
              ref.read(epubReaderControllerProvider.notifier).previousChapter();
            },
            onNextChapter: () {
              ref.read(epubReaderControllerProvider.notifier).nextChapter();
            },
          ),
        ],
      ),
    );
  }

  String _getCurrentWord(EpubReaderState state) {
    if (state.currentText.isEmpty) return '';
    
    // Split text into words and get the current one
    final words = state.currentText.split(RegExp(r'\s+'));
    if (state.currentWordIndex >= words.length) return '';
    
    return words[state.currentWordIndex];
  }

  Color _parseColor(String colorString) {
    try {
      // Remove '#' prefix and parse as hex
      final hex = colorString.replaceFirst('#', '');
      return Color(int.parse(hex, radix: 16) | 0xFF000000);
    } catch (e) {
      return Colors.black;
    }
  }
}
