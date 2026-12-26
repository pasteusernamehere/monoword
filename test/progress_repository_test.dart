import 'package:flutter_test/flutter_test.dart';
import 'package:rsvp_reader/features/reader/application/progress_repository.dart';

void main() {
  group('Progress Repository', () {
    test('saves and loads progress correctly', () async {
      final repo = ProgressRepository.inMemory();
      
      // Save progress
      await repo.saveProgress(
        bookId: 123,
        chapterIndex: 5,
        wordIndex: 150,
      );
      
      // Load it back
      final progress = await repo.loadProgress(123);
      
      expect(progress, isNotNull);
      expect(progress!.chapterIndex, equals(5));
      expect(progress.wordIndex, equals(150));
    });
    
    test('handles multiple books', () async {
      final repo = ProgressRepository.inMemory();
      
      // Save progress for book 1
      await repo.saveProgress(bookId: 1, chapterIndex: 2, wordIndex: 50);
      
      // Save progress for book 2
      await repo.saveProgress(bookId: 2, chapterIndex: 7, wordIndex: 200);
      
      // Load book 1
      final progress1 = await repo.loadProgress(1);
      expect(progress1, isNotNull);
      expect(progress1!.chapterIndex, equals(2));
      
      // Load book 2
      final progress2 = await repo.loadProgress(2);
      expect(progress2, isNotNull);
      expect(progress2!.chapterIndex, equals(7));
    });
    
    test('returns null for non-existent book', () async {
      final repo = ProgressRepository.inMemory();
      
      final progress = await repo.loadProgress(999);
      expect(progress, isNull);
    });
  });
}