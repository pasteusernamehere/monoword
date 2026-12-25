import 'package:flutter_test/flutter_test.dart';

import 'package:rsvp_reader/features/reader/application/progress_repository.dart';

void main() {
  group('ProgressRepository', () {
    test('saves and loads reading position', () async {
      // For now, we'll use a simple in-memory implementation
      final repo = ProgressRepository.inMemory();
      
      await repo.saveProgress(
        bookId: 'book123',
        chapterIndex: 2,
        wordIndex: 450,
        cfi: 'epubcfi(/6/4!/4/2)',
      );
      
      final loaded = await repo.loadProgress('book123');
      expect(loaded!.chapterIndex, 2);
      expect(loaded.wordIndex, 450);
      expect(loaded.cfi, 'epubcfi(/6/4!/4/2)');
    });
    
    test('updates existing progress on subsequent saves', () async {
      final repo = ProgressRepository.inMemory();
      
      await repo.saveProgress(bookId: 'book1', chapterIndex: 0, wordIndex: 10);
      await repo.saveProgress(bookId: 'book1', chapterIndex: 1, wordIndex: 5);
      
      final loaded = await repo.loadProgress('book1');
      expect(loaded!.chapterIndex, 1);
      expect(loaded.wordIndex, 5);
    });
    
    test('returns null for non-existent book', () async {
      final repo = ProgressRepository.inMemory();
      
      final loaded = await repo.loadProgress('nonexistent');
      expect(loaded, isNull);
    });
  });
}
