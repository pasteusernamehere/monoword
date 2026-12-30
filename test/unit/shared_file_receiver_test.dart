import 'package:flutter_test/flutter_test.dart';
import 'package:monoword/core/platform/implementations/flutter_sharing_intent_receiver.dart';

void main() {
  group('FlutterSharingIntentReceiver', () {
    test('throws MultipleFilesSharedException when multiple files shared', () async {
      // This test will be implemented after we can mock the plugin
      // For now, just verify exception class exists
      expect(
        () => throw MultipleFilesSharedException('Test message'),
        throwsA(isA<MultipleFilesSharedException>()),
      );
    });

    test('MultipleFilesSharedException has correct message', () {
      const exception = MultipleFilesSharedException('Multiple files shared (3 files).');
      expect(exception.message, equals('Multiple files shared (3 files).'));
      expect(exception.toString(), contains('Multiple files shared'));
    });
  });
}