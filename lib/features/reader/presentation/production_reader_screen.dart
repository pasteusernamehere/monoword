import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/platform/providers.dart';
import '../../../core/storage/database_provider.dart';
import '../../bookmarks/application/bookmark_controller.dart';
import '../../epub_import/application/epub_parser_service.dart';
import '../../settings/application/settings_controller.dart';
import '../application/epub_reader_controller.dart';
import 'orp_word_display.dart';

/// Production RSVP reader screen that uses the EpubReaderController.
///
/// This screen displays EPUB content in RSVP mode with ORP (Optimal Recognition Point) highlighting.
class RsvpReaderScreen extends ConsumerStatefulWidget {
  const RsvpReaderScreen({super.key, required this.bookId});

  final String bookId;

  @override
  ConsumerState<RsvpReaderScreen> createState() => _RsvpReaderScreenState();
}

class _RsvpReaderScreenState extends ConsumerState<RsvpReaderScreen> {
  bool? _showCover; // null = loading, true = show cover, false = go to reader
  Uint8List? _coverImageBytes;
  String? _loadError; // non-null when the book failed to load

  @override
  void initState() {
    super.initState();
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
            // ignore: avoid_print
            print('⏱️  Cover image loaded in ${stopwatch.elapsedMilliseconds}ms');
          } catch (e) {
            // Cover load failed, continue without cover
            // ignore: avoid_print
            print('Failed to load cover image: $e');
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
        // ignore: avoid_print
        print('⏱️  EPUB bytes loaded in ${epubStopwatch.elapsedMilliseconds}ms');
        
        // Parse the EPUB - with timing instrumentation
        final parseStopwatch = Stopwatch()..start();
        final parser = EpubParserService();
        final epubBook = await parser.parse(epubBytes);
        parseStopwatch.stop();
        // ignore: avoid_print
        print('⏱️  EPUB parsed in ${parseStopwatch.elapsedMilliseconds}ms');
        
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
        // ignore: avoid_print
        print('⏱️  Book loaded in ${loadBookStopwatch.elapsedMilliseconds}ms');
        
        // Check if there's saved progress - if so, skip cover art page
        final savedProgress = await ref.read(progressRepositoryProvider).loadProgress(bookData.id);
        if (mounted) {
          setState(() {
            _showCover = savedProgress == null; // Show cover only if no saved progress
          });
        }
        
      } catch (e) {
        // ignore: avoid_print
        print('Error loading book: $e');
        _failLoad('Error loading book: $e');
      }
    });
  }

  /// Marks the load as failed so the UI shows an error instead of spinning
  /// forever. Called on any early-return or exception path in initState.
  void _failLoad(String message) {
    // ignore: avoid_print
    print('Book load failed: $message');
    if (mounted) {
      setState(() {
        _showCover = false;
        _loadError = message;
      });
    }
  }

  /// Apply appearance settings (theme, colors, orientation, keep awake).
  void _applyAppearanceSettings(UserSettings settings) {
    // Note: These settings are applied but their actual effects depend on
    // the app's root widget and platform plugins. This method documents
    // where they would be wired in a full implementation.
    
    // themeMode: Would set MaterialApp.themeMode
    // backgroundColor/textColor: Would be used in Scaffold/OrpWordDisplay
    // screenOrientation: Would call SystemChrome.setPreferredOrientations()
    // keepScreenAwake: Would call WakelockPlus.enable()/disable()
    // showReaderControls: Would control PlaybackControls visibility
    // autoResumeEnabled: Would control resume behavior in controller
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
      
      // Apply appearance settings changes.
      _applyAppearanceSettings(next);
    });

    // Apply current settings once on first build too, in case the settings
    // were loaded from the database before this screen was mounted (so no
    // change event fires for it).
    final controller = ref.read(epubReaderControllerProvider.notifier);
    controller.setWpm(settings.defaultWpm);
    controller.setPauseConfig(settings.toPauseConfig());
    
    // Apply appearance settings on first build.
    _applyAppearanceSettings(settings);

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
            onPressed: () => context.go('/'),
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
                  onPressed: () => context.go('/'),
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
                      Colors.black.withValues(alpha: 0.3),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.7),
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
                        color: Colors.white,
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
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  // Navigate back to library using go_router
                  context.go('/');
                },
                tooltip: 'Back to Library',
                style: IconButton.styleFrom(
                  backgroundColor: Colors.black.withValues(alpha: 0.5),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: _parseColor(settings.backgroundColor),
      appBar: AppBar(
        title: Text(readerState.book?.title ?? 'Reader'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () async {
            // Save progress before navigating back (pauseReading saves progress)
            await ref.read(epubReaderControllerProvider.notifier).pauseReading();
            if (context.mounted) {
              context.go('/');
            }
          },
          tooltip: 'Back to Library',
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.bookmark_add),
            onPressed: () async {
              if (readerState.book == null) return;

              // Use the real database book ID when available.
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

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Bookmark created')),
                );
              }
            },
            tooltip: 'Add Bookmark',
          ),
          IconButton(
            icon: const Icon(Icons.bookmarks),
            onPressed: () {
              // Navigate to the bookmarks list screen for this book.
              context.push('/bookmarks/${widget.bookId}');
            },
            tooltip: 'View Bookmarks',
          ),
        ],
      ),
      body: Column(
        children: [
          // Word display takes up most of the screen - FIXED POSITION (doesn't move)
          Expanded(
            child: Center(
              child: OrpWordDisplay(
                word: _getCurrentWord(readerState),
                fontSize: settings.fontSize,
                showOrpHighlight: settings.orpHighlightingEnabled,
                orpColor: _parseColor(settings.textColor),
              ),
            ),
          ),
          
          // Progress bar with chapter markers - tap to seek
          if (readerState.book != null && readerState.tokenizedWords.isNotEmpty)
            _buildProgressBar(readerState),
          
          // Chapter selector widget - only shown when paused, above play controls
          if (!readerState.isReading && readerState.book != null)
            _buildChapterSelectorWidget(readerState),
          
          // Bottom control bar - always visible (play/pause button always on screen)
          _buildBottomControlBar(readerState, settings),
        ],
      ),
    );
  }

  String _getCurrentWord(EpubReaderState state) {
    if (state.tokenizedWords.isEmpty) return '';
    
    // Use the tokenized words from state (matches timing engine's word list)
    if (state.currentWordIndex >= state.tokenizedWords.length) return '';
    
    return state.tokenizedWords[state.currentWordIndex].text;
  }

  /// Build progress bar with tap-to-seek functionality.
  Widget _buildProgressBar(EpubReaderState readerState) {
    final totalWords = readerState.tokenizedWords.length;
    if (totalWords == 0) return const SizedBox.shrink();
    
    final currentWord = readerState.currentWordIndex;
    final progress = currentWord / totalWords;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
      ),
      child: Column(
        children: [
          // Progress bar with tap-to-seek
          GestureDetector(
            onTapDown: (details) {
              final box = context.findRenderObject() as RenderBox?;
              if (box == null) return;
              
              final localX = details.globalPosition.dx - box.localToGlobal(Offset.zero).dx;
              final barWidth = box.size.width - 32; // Account for padding
              final tapProgress = (localX / barWidth).clamp(0.0, 1.0);
              final targetWordIndex = (tapProgress * totalWords).round();
              
              ref.read(epubReaderControllerProvider.notifier).seekToWord(targetWordIndex);
            },
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: progress.clamp(0.0, 1.0),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          
          // Time/word indicators
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${currentWord + 1}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  '$totalWords',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Build chapter selector widget shown when paused (above play controls).
  Widget _buildChapterSelectorWidget(EpubReaderState readerState) {
    final book = readerState.book!;
    final currentChapter = readerState.currentChapterIndex;
    
    if (book.chapters.isEmpty) return const SizedBox.shrink();
    
    final chapterTitle = book.chapters[currentChapter].title ?? 'Chapter ${currentChapter + 1}';
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        border: Border(
          top: BorderSide(
            color: Theme.of(context).dividerColor.withValues(alpha: 0.3),
          ),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.menu_book,
            size: 20,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: InkWell(
              onTap: () => _showChapterSelector(readerState),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Chapter ${currentChapter + 1} of ${book.chapters.length}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      chapterTitle,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Icon(
            Icons.arrow_drop_down,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }

  /// Build bottom control bar with play/pause and chapter navigation.
  /// Always visible - play/pause button is always on screen.
  Widget _buildBottomControlBar(EpubReaderState readerState, UserSettings settings) {
    final book = readerState.book;
    final currentChapter = readerState.currentChapterIndex;
    final totalChapters = book?.chapters.length ?? 0;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: Theme.of(context).dividerColor.withValues(alpha: 0.3),
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Previous chapter button
          IconButton(
            icon: const Icon(Icons.skip_previous, size: 28),
            onPressed: (book != null && currentChapter > 0)
                ? () {
                    ref.read(epubReaderControllerProvider.notifier).previousChapter();
                  }
                : null,
            tooltip: 'Previous chapter',
            iconSize: 28,
          ),
          
          // Rewind 3 words button
          IconButton(
            icon: const Icon(Icons.replay_5, size: 28),
            onPressed: () {
              ref.read(epubReaderControllerProvider.notifier).rewindWords(3);
            },
            tooltip: 'Back 3 words',
            iconSize: 28,
          ),
          
          // Play/Pause button - always visible and centered
          FloatingActionButton(
            onPressed: () {
              final controller = ref.read(epubReaderControllerProvider.notifier);
              if (readerState.isReading) {
                controller.pauseReading();
              } else {
                controller.startReading();
              }
            },
            tooltip: readerState.isReading ? 'Pause' : 'Play',
            child: Icon(
              readerState.isReading ? Icons.pause : Icons.play_arrow,
              size: 32,
            ),
          ),
          
          // Fast forward 3 words button
          IconButton(
            icon: const Icon(Icons.forward_5, size: 28),
            onPressed: () {
              ref.read(epubReaderControllerProvider.notifier).forwardWords(3);
            },
            tooltip: 'Forward 3 words',
            iconSize: 28,
          ),
          
          // Next chapter button
          IconButton(
            icon: const Icon(Icons.skip_next, size: 28),
            onPressed: (book != null && currentChapter < totalChapters - 1)
                ? () {
                    ref.read(epubReaderControllerProvider.notifier).nextChapter();
                  }
                : null,
            tooltip: 'Next chapter',
            iconSize: 28,
          ),
        ],
      ),
    );
  }

  /// Show chapter selector dialog for quick navigation.
  void _showChapterSelector(EpubReaderState readerState) {
    final book = readerState.book!;
    final currentChapter = readerState.currentChapterIndex;
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Select Chapter'),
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
                      ? Icon(Icons.play_arrow, color: Theme.of(context).colorScheme.primary)
                      : null,
                  title: Text(
                    '${index + 1}. $title',
                    style: isCurrent
                        ? TextStyle(fontWeight: FontWeight.bold)
                        : null,
                  ),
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

  /// Parse a hex color string (e.g., '#FFFFFF') to a Color.
  ///
  /// Returns null if the color string is invalid or null.
  Color? _parseColor(String? colorString) {
    if (colorString == null || colorString.isEmpty) return null;
    
    final hex = colorString.replaceAll('#', '');
    if (hex.length != 6 && hex.length != 8) return null;
    
    final value = int.tryParse(hex, radix: 16);
    if (value == null) return null;
    
    return Color(hex.length == 8 ? value : 0xFF000000 | value);
  }
}
