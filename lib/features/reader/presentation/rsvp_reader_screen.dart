import 'dart:developer' as developer;
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../app/router.dart';
import '../../../app/theme/reading_font.dart';
import '../../../core/platform/providers.dart';
import '../../../core/storage/database_provider.dart';
import '../../../l10n/l10n.dart';
import '../../epub_import/application/epub_parser_service.dart';
import '../../settings/application/settings_controller.dart';
import '../application/book_open_error.dart';
import '../application/epub_reader_controller.dart';
import 'widgets/book_cover.dart';
import 'widgets/book_error.dart';
import 'widgets/reader_controls.dart';

/// Shows a book one word at a time.
class RsvpReaderScreen extends ConsumerStatefulWidget {
  const RsvpReaderScreen({super.key, required this.bookId});

  final int bookId;

  @override
  ConsumerState<RsvpReaderScreen> createState() => _RsvpReaderScreenState();
}

class _RsvpReaderScreenState extends ConsumerState<RsvpReaderScreen>
    with WidgetsBindingObserver {
  bool _isLoading = true;
  BookOpenError? _error;

  /// Set while the cover of a book that was never opened is shown.
  Uint8List? _cover;

  bool _wasReadingBeforeBackground = false;

  EpubReaderController get _controller =>
      ref.read(epubReaderControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Providers must not change while the widget tree is being built.
    Future.microtask(_open);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    WakelockPlus.disable();
    super.dispose();
  }

  Future<void> _open() async {
    try {
      final cover = await _loadBook();
      if (mounted) setState(() => _cover = cover);
    } catch (e, stackTrace) {
      developer.log(
        'Could not open book ${widget.bookId}',
        name: 'RsvpReaderScreen',
        error: e,
        stackTrace: stackTrace,
      );
      if (mounted) {
        setState(() => _error = e is BookOpenError ? e : BookOpenError.unreadable);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Loads the book into the controller and returns the cover to show first.
  Future<Uint8List?> _loadBook() async {
    final db = ref.read(databaseProvider);
    final storage = ref.read(documentStorageProvider);
    final controller = _controller;

    final book = await db.getBook(widget.bookId);
    if (book == null) throw BookOpenError.notInLibrary;
    final bytes = await storage.loadDocument(book.storageKey);
    if (bytes == null) throw BookOpenError.fileMissing;

    final isNew = await db.getProgress(book.id) == null;
    final parsed = await EpubParserService().parse(bytes);
    // The user may have left and opened another book in the same controller.
    if (!mounted) return null;

    await controller.loadBook(
      parsed,
      storageKey: book.storageKey,
      databaseBookId: book.id,
    );
    return isNew ? book.coverImageBytes : null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final autoResume = ref.read(settingsControllerProvider).autoResumeEnabled;
      if (autoResume && _wasReadingBeforeBackground) _controller.startReading();
      _wasReadingBeforeBackground = false;
    } else if (ref.read(epubReaderControllerProvider).isReading) {
      // Several states are reported on the way to the background; only the
      // first one still sees the book playing.
      _wasReadingBeforeBackground = true;
      _controller.pauseReading();
    }
  }

  /// Keeps the screen on exactly while words are playing.
  void _syncWakelock(bool isReading) => WakelockPlus.toggle(
        enable:
            isReading && ref.read(settingsControllerProvider).keepScreenAwake,
      );

  void _toLibrary() => context.goNamed(RouteNames.library);

  @override
  Widget build(BuildContext context) {
    ref.listen(
      epubReaderControllerProvider.select((state) => state.isReading),
      (_, isReading) => _syncWakelock(isReading),
    );

    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_error case final error?) {
      final l10n = context.l10n;
      return BookError(
        message: switch (error) {
          BookOpenError.notInLibrary => l10n.openErrorNotInLibrary,
          BookOpenError.fileMissing => l10n.openErrorFileMissing,
          BookOpenError.unreadable => l10n.openErrorUnreadable,
        },
        onBack: _toLibrary,
      );
    }

    final reader = ref.watch(epubReaderControllerProvider);
    if (_cover case final cover?) {
      return BookCover(
        image: cover,
        title: context.l10n.bookTitle(reader.book?.title),
        onStart: () => setState(() => _cover = null),
        onBack: _toLibrary,
      );
    }

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        // The controller outlives this screen, so leaving by any route,
        // including the system back gesture, has to stop playback.
        if (didPop) _controller.pauseReading();
      },
      child: Scaffold(
        body: GestureDetector(
          onTap: reader.isReading ? _controller.pauseReading : null,
          behavior: HitTestBehavior.opaque,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _Word(reader),
              if (!reader.isReading) const ReaderControls(),
            ],
          ),
        ),
      ),
    );
  }
}

/// The current word in the middle of the screen.
class _Word extends ConsumerWidget {
  const _Word(this.state);

  final EpubReaderState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      // Long words shrink instead of running off the screen.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          state.currentWord,
          style: ReadingFont.forSetting(settings.fontFamily).copyWith(
            fontSize: settings.fontSize,
            fontWeight: FontWeight.w500,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          textDirection: state.textDirection,
          softWrap: false,
          maxLines: 1,
        ),
      ),
    );
  }
}
