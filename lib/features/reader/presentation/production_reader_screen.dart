import 'dart:developer' as developer;
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../core/platform/providers.dart';
import '../../../core/storage/database_provider.dart';
import '../../../app/router.dart';
import '../../bookmarks/application/bookmark_controller.dart';
import '../../epub_import/application/epub_parser_service.dart';
import '../../settings/application/settings_controller.dart';
import '../application/epub_reader_controller.dart';
import 'widgets/chapter_indicator.dart';

/// Production RSVP reader screen that uses the EpubReaderController.
///
/// This screen displays EPUB content in RSVP mode with ORP (Optimal Recognition Point) highlighting.
class RsvpReaderScreen extends ConsumerStatefulWidget {
  const RsvpReaderScreen({
    super.key, 
    required this.bookId,
    this.initialChapterIndex,
    this.initialWordIndex,
  });

  final String bookId;
  final int? initialChapterIndex;
  final int? initialWordIndex;

  @override
  ConsumerState<RsvpReaderScreen> createState() => _RsvpReaderScreenState();
}

class _RsvpReaderScreenState extends ConsumerState<RsvpReaderScreen> with WidgetsBindingObserver {
  bool? _showCover; // null = loading, true = show cover, false = go to reader
  Uint8List? _coverImageBytes;
  String? _loadError; // non-null when the book failed to load
  bool _wasReadingBeforeBackground = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Load the book when screen initializes
    Future.microtask(() async {
      final db = ref.read(databaseProvider);
      final storage = ref.read(documentStorageProvider);
      final controller = ref.read(epubReaderControllerProvider.notifier);
      
      try {
        // Get book from database
        final bookIdInt = int.tryParse(widget.bookId);
        if (bookIdInt == null) {
          _failLoad('Invalid book ID: ${widget.bookId}');
          return;
        }
        
        final bookData = await db.getBook(bookIdInt);
        if (bookData == null) {
          _failLoad('Book not found in database (id: $bookIdInt)');
          return;
        }
        
        // Load cover image if available - with timing instrumentation
        if (bookData.coverImagePath != null) {
          try {
            final stopwatch = Stopwatch()..start();
            _coverImageBytes = await storage.loadDocument(bookData.coverImagePath!);
            stopwatch.stop();
            developer.log('Cover image loaded in ${stopwatch.elapsedMilliseconds}ms', name: 'ProductionReaderScreen');
          } catch (e) {
            // Cover load failed, continue without cover
            developer.log('Failed to load cover image: $e', name: 'ProductionReaderScreen');
          }
        }
        
        // Load the EPUB bytes from storage - with timing instrumentation
        final epubStopwatch = Stopwatch()..start();
        final epubBytes = await storage.loadDocument(bookData.storageKey);
        if (epubBytes == null) {
          _failLoad('Could not load EPUB file for book ${bookData.title}');
          return;
        }
        epubStopwatch.stop();
        developer.log('EPUB bytes loaded in ${epubStopwatch.elapsedMilliseconds}ms', name: 'ProductionReaderScreen');
        
        // Parse the EPUB - with timing instrumentation
        final parseStopwatch = Stopwatch()..start();
        final parser = EpubParserService();
        final epubBook = await parser.parse(epubBytes);
        parseStopwatch.stop();
        developer.log('EPUB parsed in ${parseStopwatch.elapsedMilliseconds}ms', name: 'ProductionReaderScreen');
        
        // Load the book into the controller with its storage key so
        // lazy chapter loading can find the EPUB bytes, and with the
        // real database ID for progress/bookmark/session tracking.
        final loadBookStopwatch = Stopwatch()..start();
        await controller.loadBook(
          epubBook,
          storageKey: bookData.storageKey,
          databaseBookId: bookData.id,
        );
        loadBookStopwatch.stop();
        developer.log('Book loaded in ${loadBookStopwatch.elapsedMilliseconds}ms', name: 'ProductionReaderScreen');
        
        // Check if there's saved progress - if so, skip cover art page
        final savedProgress = await ref.read(progressRepositoryProvider).loadProgress(bookData.id);
        if (mounted) {
          setState(() {
            _showCover = savedProgress == null; // Show cover only if no saved progress
          });
        }
        
        // If initial position was provided (from bookmark), seek to it
        if (widget.initialChapterIndex != null && widget.initialWordIndex != null) {
          await controller.seekToChapter(widget.initialChapterIndex!);
          await controller.seekToWord(widget.initialWordIndex!);
        }
        
      } catch (e) {
        developer.log('Error loading book: $e', name: 'ProductionReaderScreen');
        _failLoad('Error loading book: $e');
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    WakelockPlus.disable(); // Ensure wakelock is off when leaving screen
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final settings = ref.read(settingsControllerProvider);
    final readerState = ref.read(epubReaderControllerProvider);
    
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
        // Store whether we were reading before backgrounding
        _wasReadingBeforeBackground = readerState.isReading;
        break;
        
      case AppLifecycleState.resumed:
        // Auto-resume if enabled and was reading before
        if (settings.autoResumeEnabled && _wasReadingBeforeBackground) {
          ref.read(epubReaderControllerProvider.notifier).startReading();
        }
        break;
        
      default:
        break;
    }
  }

  /// Marks the load as failed so the UI shows an error instead of spinning
  /// forever. Called on any early-return or exception path in initState.
  void _failLoad(String message) {
    developer.log('Book load failed: $message', name: 'ProductionReaderScreen');
    if (mounted) {
      setState(() {
        _showCover = false;
        _loadError = message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsControllerProvider);
    final readerState = ref.watch(epubReaderControllerProvider);

    // Push the user's configured WPM and pause multipliers into the timing
    // engine whenever settings change (including the async load from the
    // database). The engine is never recreated, so an in-progress book load
    // or playback session survives settings updates.
    ref.listen<UserSettings>(settingsControllerProvider, (previous, next) {
      final controller = ref.read(epubReaderControllerProvider.notifier);
      controller.setWpm(next.defaultWpm);
      if (previous == null ||
          previous.toPauseConfig() != next.toPauseConfig()) {
        controller.setPauseConfig(next.toPauseConfig());
      }
    });

    // Apply current settings once on first build too, in case the settings
    // were loaded from the database before this screen was mounted (so no
    // change event fires for it).
    final controller = ref.read(epubReaderControllerProvider.notifier);
    controller.setWpm(settings.defaultWpm);
    controller.setPauseConfig(settings.toPauseConfig());

    // Show loading state while determining whether to show cover or reader
    if (_showCover == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // Show a load error instead of spinning forever when the book failed.
    if (_loadError != null) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => context.goNamed(RouteNames.library),
            tooltip: 'Back to Library',
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 64,
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(height: 16),
                Text(
                  'Could not open this book',
                  style: Theme.of(context).textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  _loadError!,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => context.goNamed(RouteNames.library),
                  child: const Text('Back to Library'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Show cover art page if we have a cover and haven't started reading yet
    if (_showCover! && _coverImageBytes != null) {
      return Scaffold(
        body: Stack(
          children: [
            // Cover image background - respect aspect ratio
            Positioned.fill(
              child: InteractiveViewer(
                child: Image.memory(
                  _coverImageBytes!,
                  fit: BoxFit.contain, // Respect aspect ratio
                  width: double.infinity,
                  height: double.infinity,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: Theme.of(context).colorScheme.primaryContainer,
                    );
                  },
                ),
              ),
            ),
            
            // Gradient overlay for better text readability
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Theme.of(context).colorScheme.surface.withValues(alpha: 0.3),
                      Colors.transparent,
                      Theme.of(context).colorScheme.surface.withValues(alpha: 0.7),
                    ],
                  ),
                ),
              ),
            ),
            
            // Book title and start button
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      readerState.book?.title ?? 'Loading...',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.bold,
                        shadows: const [
                          Shadow(
                            color: Colors.black54,
                            offset: Offset(0, 2),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: () {
                        setState(() {
                          _showCover = false;
                        });
                      },
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Start Reading'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 32,
                          vertical: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            // Back button in top left - MUST be last to be on top and receive touches
            Positioned(
              top: MediaQuery.of(context).padding.top + 8,
              left: 8,
              child: IconButton(
                icon: Icon(Icons.arrow_back, color: Theme.of(context).colorScheme.onSurface),
                onPressed: () {
                  // Navigate back to library using go_router
                  context.goNamed(RouteNames.library);
                },
                tooltip: 'Back to Library',
                style: IconButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.surface.withValues(alpha: 0.5),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: GestureDetector(
        onTap: () {
          // Pause immediately when user taps anywhere on the screen
          if (readerState.isReading) {
            ref.read(epubReaderControllerProvider.notifier).pauseReading();
          }
        },
        behavior: HitTestBehavior.translucent,
        child: Stack(
          children: [
            // Word display - centered text
            Positioned.fill(
              child: Center(
                child: Text(
                  _getCurrentWord(readerState),
                  style: TextStyle(
                    fontSize: settings.fontSize,
                    fontWeight: FontWeight.w500,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  textAlign: TextAlign.center,
                  softWrap: false,
                  maxLines: 1,
                ),
              ),
            ),
            
            // Navigation overlay - only shown when paused, overlaid on text in middle
            // Positioned below top overlay and above bottom overlay
            if (!readerState.isReading)
              Positioned(
                top: MediaQuery.of(context).padding.top + 56, // Below top overlay
                bottom: 80, // Above bottom overlay
                left: 0,
                right: 0,
                child: _buildNavigationOverlay(readerState),
              ),
            
            // Bottom overlay controls - only shown when paused (chapter and bookmark actions)
            if (!readerState.isReading)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: _buildBottomOverlayControls(readerState),
              ),
            
            // Top overlay - back button, book title, and settings (only shown when paused)
            if (!readerState.isReading)
              _buildTopOverlay(readerState),
          ],
        ),
      ),
    );
  }

  String _getCurrentWord(EpubReaderState state) {
    if (state.tokenizedWords.isEmpty) return '';
    
    // Use the tokenized words from state (matches timing engine's word list)
    if (state.currentWordIndex >= state.tokenizedWords.length) return '';
    
    return state.tokenizedWords[state.currentWordIndex].text;
  }

  /// Build top overlay with back button, book title, and settings (only shown when paused).
  Widget _buildTopOverlay(EpubReaderState readerState) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.9),
        ),
        child: Row(
          children: [
            // Back button
            IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () async {
                // Save progress before navigating back
                await ref.read(epubReaderControllerProvider.notifier).pauseReading();
                if (!mounted) return;
                if (context.mounted) {
                  // Use pop() to go back to previous screen (not always library)
                  context.pop();
                }
              },
              tooltip: 'Back',
            ),
            
            // Book title
            Expanded(
              child: Text(
                readerState.book?.title ?? 'Reader',
                style: Theme.of(context).textTheme.titleMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            
            // Settings gear icon
            IconButton(
              icon: Icon(Icons.settings, color: Theme.of(context).colorScheme.onSurface),
              onPressed: () {
                context.pushNamed(RouteNames.settings);
              },
              tooltip: 'Settings',
            ),
          ],
        ),
      ),
    );
  }

  /// Build navigation overlay shown when paused (overlaid on text in middle).
  Widget _buildNavigationOverlay(EpubReaderState readerState) {
    final book = readerState.book;
    final currentChapter = readerState.currentChapterIndex;
    final totalChapters = book?.chapters.length ?? 0;
    
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.9),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Enhanced chapter indicator (opens dialog on tap)
            if (book != null && book.chapters.isNotEmpty)
              ChapterIndicator(
                state: readerState,
                onTap: () => _showChapterDialog(readerState),
              ),
            const SizedBox(height: 24),
            
            // Navigation controls row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // Previous chapter button
                IconButton(
                  icon: const Icon(Icons.skip_previous, size: 32),
                  onPressed: (book != null && currentChapter > 0)
                      ? () {
                          ref.read(epubReaderControllerProvider.notifier).previousChapter();
                        }
                      : null,
                  tooltip: 'Previous chapter',
                  iconSize: 32,
                ),
                
                // Rewind button
                IconButton(
                  icon: const Icon(Icons.fast_rewind, size: 32),
                  onPressed: () {
                    ref.read(epubReaderControllerProvider.notifier).rewindWords(3);
                  },
                  tooltip: 'Back 3 words',
                  iconSize: 32,
                ),
                
                // Play/Pause button (large, centered)
                FloatingActionButton(
                  onPressed: () {
                    final isReading = ref.read(epubReaderControllerProvider).isReading;
                    final settings = ref.read(settingsControllerProvider);
                    if (isReading) {
                      ref.read(epubReaderControllerProvider.notifier).pauseReading();
                      // Disable wakelock when pausing
                      if (settings.keepScreenAwake) {
                        WakelockPlus.disable();
                      }
                    } else {
                      ref.read(epubReaderControllerProvider.notifier).startReading();
                      // Enable wakelock when starting to read
                      if (settings.keepScreenAwake) {
                        WakelockPlus.enable();
                      }
                    }
                  },
                  tooltip: ref.watch(epubReaderControllerProvider.select((s) => s.isReading)) 
                      ? 'Pause' 
                      : 'Play',
                  child: Icon(
                    ref.watch(epubReaderControllerProvider.select((s) => s.isReading))
                        ? Icons.pause
                        : Icons.play_arrow,
                    size: 32,
                  ),
                ),
                
                // Fast forward button
                IconButton(
                  icon: const Icon(Icons.fast_forward, size: 32),
                  onPressed: () {
                    ref.read(epubReaderControllerProvider.notifier).forwardWords(3);
                  },
                  tooltip: 'Forward 3 words',
                  iconSize: 32,
                ),
                
                // Next chapter button
                IconButton(
                  icon: const Icon(Icons.skip_next, size: 32),
                  onPressed: (book != null && currentChapter < totalChapters - 1)
                      ? () {
                          ref.read(epubReaderControllerProvider.notifier).nextChapter();
                        }
                      : null,
                  tooltip: 'Next chapter',
                  iconSize: 32,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Show table of contents dialog.
  void _showChapterDialog(EpubReaderState readerState) {
    final book = readerState.book!;
    final currentChapter = readerState.currentChapterIndex;
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Table of Contents'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: book.chapters.length,
              itemBuilder: (context, index) {
                final chapter = book.chapters[index];
                final title = chapter.title ?? 'Chapter ${index + 1}';
                final isCurrent = index == currentChapter;
                
                return ListTile(
                  leading: isCurrent
                      ? Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primaryContainer,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.play_arrow,
                            color: Theme.of(context).colorScheme.onPrimaryContainer,
                            size: 20,
                          ),
                        )
                      : null,
                  title: Text(
                    title,
                    style: isCurrent
                        ? TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.primary,
                          )
                        : null,
                  ),
                  trailing: isCurrent
                      ? Icon(
                          Icons.check_circle,
                          color: Theme.of(context).colorScheme.primary,
                          size: 20,
                        )
                      : null,
                  onTap: () {
                    Navigator.of(context).pop();
                    ref.read(epubReaderControllerProvider.notifier).seekToChapter(index);
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
          ],
        );
      },
    );
  }

  /// Build bottom overlay controls shown when paused (chapter and bookmark actions).
  Widget _buildBottomOverlayControls(EpubReaderState readerState) {
    final book = readerState.book;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.9),
        border: Border(
          top: BorderSide(
            color: Theme.of(context).dividerColor.withValues(alpha: 0.3),
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Chapter selector button (opens dialog) - moved to bottom left
          if (book != null && book.chapters.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.menu_book, size: 28),
              onPressed: () => _showChapterDialog(readerState),
              tooltip: 'Table of Contents',
              iconSize: 28,
            ),
          
          // Add bookmark button
          IconButton(
            icon: const Icon(Icons.bookmark_add, size: 28),
            onPressed: () async {
              if (readerState.book == null) return;

              final bookId =
                  readerState.databaseBookId ??
                  readerState.book!.title.hashCode;

              await ref
                  .read(bookmarkControllerProvider.notifier)
                  .addBookmark(
                    bookId: bookId,
                    chapterIndex: readerState.currentChapterIndex,
                    wordIndex: readerState.currentWordIndex,
                    description:
                        'Bookmark at word ${readerState.currentWordIndex}',
                  );

              if (mounted && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Bookmark created')),
                );
              }
            },
            tooltip: 'Add Bookmark',
            iconSize: 28,
          ),
          
          // View bookmarks button
          IconButton(
            icon: const Icon(Icons.bookmarks, size: 28),
            onPressed: () {
              context.pushNamed(
                RouteNames.bookmarks,
                pathParameters: {'bookId': widget.bookId},
              );
            },
            tooltip: 'View Bookmarks',
            iconSize: 28,
          ),
        ],
      ),
    );
  }



}
