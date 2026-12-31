import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoword/core/platform/document_picker.dart';
import 'package:monoword/core/platform/providers.dart';
import 'package:monoword/core/platform/shared_file_receiver.dart';
import 'package:monoword/core/storage/database.dart';
import 'package:monoword/core/storage/database_provider.dart';
import 'package:monoword/main.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:wakelock_plus_platform_interface/wakelock_plus_platform_interface.dart';

import '../mocks/in_memory_document_storage.dart';

/// Records whether the screen is being kept awake.
class FakeWakelock extends WakelockPlusPlatformInterface {
  bool isOn = false;

  @override
  bool get isMock => true;

  @override
  Future<void> toggle({required bool enable}) async => isOn = enable;

  @override
  Future<bool> get enabled async => isOn;
}

class FakeDocumentPicker implements DocumentPicker {
  PickedFile? file;

  @override
  Future<PickedFile?> pickEpub() async => file;
}

class NoSharedFiles implements SharedFileReceiver {
  @override
  Stream<SharedFile> get sharedFiles => const Stream.empty();

  @override
  Future<SharedFile?> getInitialSharedFile() async => null;

  @override
  void dispose() {}
}

/// The real [MonoWordApp] on an in-memory database and file store.
class TestApp {
  TestApp({SharedFileReceiver? sharedFiles})
      : sharedFiles = sharedFiles ?? NoSharedFiles() {
    wakelockPlusPlatformInstance = wakelock;
    addTearDown(db.close);
  }

  final db = AppDatabase.forTesting();
  final storage = InMemoryDocumentStorage();
  final picker = FakeDocumentPicker();
  final wakelock = FakeWakelock();
  final SharedFileReceiver sharedFiles;

  static Uint8List fixture(String name) =>
      File('test/fixtures/epubs/$name').readAsBytesSync();

  /// Adds the ten-chapter Moby Dick fixture, optionally with saved progress.
  Future<int> addBook({
    String title = 'Moby Dick',
    String fixtureName = 'moby_dick.epub',
    int? chapter,
    int word = 0,
  }) async {
    final key = await storage.saveDocument(
      fixture(fixtureName),
      '$title.epub',
    );
    final id = await db.insertBook(
      BooksCompanion.insert(
        title: title,
        author: const Value('Author'),
        storageKey: key,
      ),
    );
    if (chapter != null) {
      await db.saveProgress(
        ReadingProgressCompanion.insert(
          bookId: id,
          chapterIndex: Value(chapter),
          wordIndex: Value(word),
        ),
      );
    }
    return id;
  }

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          documentStorageProvider.overrideWithValue(storage),
          documentPickerProvider.overrideWithValue(picker),
          sharedFileReceiverProvider.overrideWithValue(sharedFiles),
        ],
        child: const MonoWordApp(),
      ),
    );
    await settle(tester);
  }

  /// Lets real async work (database, EPUB parsing) finish between frames.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Taps a book in the library and waits for the reader.
  Future<void> openBook(WidgetTester tester, {String title = 'Moby Dick'}) async {
    await tester.tap(find.text(title));
    await settle(tester);
    await settle(tester);
  }
}
