import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoword/core/models/pause_config.dart';
import 'package:monoword/core/services/timing_engine.dart';
import 'package:monoword/core/services/word_tokenizer.dart';

/// Records when each word is shown.
class Recorder {
  Recorder(this.clock, {int wpm = 600, PauseConfig pauses = const PauseConfig()}) {
    engine = TimingEngine(
      wpm: wpm,
      pauses: pauses,
      onWord: (index) => shown[index] = clock.elapsed.inMilliseconds,
      onFinished: () => finished = clock.elapsed.inMilliseconds,
    );
  }

  final FakeAsync clock;
  late final TimingEngine engine;

  /// Milliseconds at which each word appeared, by word index.
  final shown = <int, int>{};
  int? finished;

  void play(String text, {int from = 0}) =>
      engine.start(WordTokenizer.tokenize(text), from: from);
}

void main() {
  test('shows the first word at once and the others at the set speed', () {
    fakeAsync((clock) {
      final recorder = Recorder(clock)..play('a cat sat');
      expect(recorder.shown, {0: 0});
      clock.elapse(const Duration(minutes: 1));
      expect(recorder.shown, {0: 0, 1: 100, 2: 200});
      expect(recorder.finished, 300);
    });
  });

  test('every speed on offer is exact', () {
    for (final wpm in [100, 300, 700, 1000]) {
      fakeAsync((clock) {
        final recorder = Recorder(clock, wpm: wpm)..play('cat ' * wpm);
        clock.elapse(const Duration(minutes: 2));
        expect(recorder.finished, closeTo(60000, 5), reason: '$wpm WPM');
      });
    }
  });

  test('each mark holds its own word for its own multiplier', () {
    const pauses = PauseConfig(
      comma: 2,
      semicolon: 3,
      colon: 4,
      period: 5,
      questionMark: 6,
      exclamation: 7,
      paragraph: 8,
    );
    fakeAsync((clock) {
      final recorder = Recorder(clock, pauses: pauses)
        ..play('a, a; a: a. a? a! a\n\na a');
      clock.elapse(const Duration(minutes: 1));
      final times = [...recorder.shown.values, recorder.finished!];
      expect(
        [for (var i = 1; i < times.length; i++) times[i] - times[i - 1]],
        [200, 300, 400, 500, 600, 700, 100, 800, 100],
      );
    });
  });

  test('a rest is added to the time for a long word, not multiplied', () {
    final engine = TimingEngine(wpm: 600, onWord: (_) {}, onFinished: () {});
    int milliseconds(String word) => engine
        .durationOf(WordTokenizer.tokenize(word).single)
        .inMilliseconds;

    expect(milliseconds('extraordinarily'), greaterThan(150));
    expect(
      milliseconds('extraordinarily.') - milliseconds('extraordinarily'),
      milliseconds('zebras.') - milliseconds('zebras'),
    );
  });

  test('starts at the given word and stops on request', () {
    fakeAsync((clock) {
      final recorder = Recorder(clock)..play('a b c d e f', from: 2);
      clock.elapse(const Duration(milliseconds: 150));
      expect(recorder.shown.keys, [2, 3]);

      recorder.engine.stop();
      clock.elapse(const Duration(minutes: 1));
      expect(recorder.shown.keys, [2, 3]);
      expect(recorder.finished, isNull);
    });
  });

  test('starting again replaces what was playing', () {
    fakeAsync((clock) {
      final recorder = Recorder(clock)
        ..play('a b c d')
        ..play('a b', from: 1);
      clock.elapse(const Duration(minutes: 1));
      expect(recorder.shown.keys, [0, 1]);
      expect(recorder.finished, 100);
    });
  });

  test('changes apply from the next word on', () {
    fakeAsync((clock) {
      final recorder = Recorder(clock)..play('a b, c d');
      recorder.engine.wpm = 300;
      clock.elapse(const Duration(milliseconds: 100));
      recorder.engine.pauses = const PauseConfig(comma: 1);
      clock.elapse(const Duration(minutes: 1));
      expect(recorder.shown, {0: 0, 1: 100, 2: 400, 3: 600});
    });
  });

  test('may be stopped from its own callback', () {
    fakeAsync((clock) {
      final shown = <int>[];
      late final TimingEngine engine;
      engine = TimingEngine(
        onWord: (index) {
          shown.add(index);
          if (index == 1) engine.stop();
        },
        onFinished: () => fail('stopped before the end'),
      );
      engine.start(WordTokenizer.tokenize('a b c'));
      clock.elapse(const Duration(minutes: 1));
      expect(shown, [0, 1]);
    });
  });
}
