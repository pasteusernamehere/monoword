import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/timing_engine.dart';
import '../../settings/application/settings_controller.dart';
import 'epub_reader_controller.dart';

/// How long the rest of the chapter takes at the current speed and pauses.
///
/// Only watch it while the book is paused: during playback it would add up the
/// whole chapter again for every word.
final chapterTimeLeftProvider = Provider.autoDispose<Duration>((ref) {
  final (words, index) = ref.watch(
    epubReaderControllerProvider
        .select((state) => (state.tokenizedWords, state.currentWordIndex)),
  );
  final (wpm, pauses) = ref.watch(
    settingsControllerProvider
        .select((settings) => (settings.defaultWpm, settings.pauses)),
  );

  var left = Duration.zero;
  for (final word in words.skip(index)) {
    left += wordDuration(word, wpm: wpm, pauses: pauses);
  }
  return left;
});
