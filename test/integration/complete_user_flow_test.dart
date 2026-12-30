import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:monoword/core/storage/database.dart';
import 'package:monoword/core/storage/database_provider.dart';
import 'package:monoword/features/reader/application/progress_repository.dart';
import 'package:monoword/features/bookmarks/application/bookmark_controller.dart';
import 'package:monoword/features/settings/application/settings_controller.dart';

/// Integration test for complete user flow:
/// Import → Read → Bookmark → Change Settings → Persist → Reload
void main() {
  group('Complete User Flow Integration', () {
    late AppDatabase db;

    setUp(() async {
      db = AppDatabase.forTesting();
    });

    tearDown(() async {
      await db.close();
    });

    test('reading progress persists across controller instances', () async {
      // Simulate first reading session
      final repo1 = DatabaseProgressRepository(db);
      await repo1.saveProgress(bookId: 1, chapterIndex: 2, wordIndex: 150);

      // Simulate app restart - create new repository instance
      final repo2 = DatabaseProgressRepository(db);
      final progress = await repo2.loadProgress(1);

      expect(progress, isNotNull);
      expect(progress!.chapterIndex, equals(2));
      expect(progress.wordIndex, equals(150));
    });

    test('bookmarks persist across controller instances', () async {
      // Create bookmark in first session
      final container1 = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db)],
      );
      addTearDown(container1.dispose);
      final controller1 = container1.read(bookmarkControllerProvider.notifier);
      await controller1.addBookmark(
        bookId: 1,
        chapterIndex: 3,
        wordIndex: 200,
        description: 'Important passage',
      );

      // Simulate app restart - create new controller instance
      final container2 = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db)],
      );
      addTearDown(container2.dispose);
      final controller2 = container2.read(bookmarkControllerProvider.notifier);
      final bookmarks = await controller2.getBookmarksForBook(1);

      expect(bookmarks.length, equals(1));
      expect(bookmarks[0].chapterIndex, equals(3));
      expect(bookmarks[0].wordIndex, equals(200));
      expect(bookmarks[0].description, equals('Important passage'));
    });

    test('settings persist across controller instances', () async {
      // Change settings in first session
      final container1 = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db)],
      );
      addTearDown(container1.dispose);
      final controller1 = container1.read(settingsControllerProvider.notifier);
      await Future.delayed(const Duration(milliseconds: 50)); // Wait for load
      controller1.setDefaultWpm(450);
      controller1.setFontSize(32.0);

      // Simulate app restart - create new controller instance
      final container2 = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db)],
      );
      addTearDown(container2.dispose);
      final controller2 = container2.read(settingsControllerProvider.notifier);
      await Future.delayed(const Duration(milliseconds: 50)); // Wait for load

      expect(controller2.state.defaultWpm, equals(450));
      expect(controller2.state.fontSize, equals(32.0));
    });

    test('multiple books can have independent progress', () async {
      final repo = DatabaseProgressRepository(db);

      // Save progress for book 1
      await repo.saveProgress(bookId: 1, chapterIndex: 1, wordIndex: 50);

      // Save progress for book 2
      await repo.saveProgress(bookId: 2, chapterIndex: 5, wordIndex: 300);

      // Load and verify both are independent
      final progress1 = await repo.loadProgress(1);
      final progress2 = await repo.loadProgress(2);

      expect(progress1!.chapterIndex, equals(1));
      expect(progress1.wordIndex, equals(50));
      expect(progress2!.chapterIndex, equals(5));
      expect(progress2.wordIndex, equals(300));
    });
  });
}
