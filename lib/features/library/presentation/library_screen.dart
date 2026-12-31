import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../epub_import/application/import_controller.dart';
import '../../epub_import/presentation/import_error_text.dart';
import '../../../app/router.dart';
import '../../../l10n/l10n.dart';
import '../application/library_controller.dart';
import 'book_card.dart';

/// Library screen - displays imported books in a grid or list view.
///
/// This is the main home screen showing all books in the user's library.
class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  @override
  void initState() {
    super.initState();
    // Load books when screen initializes
    Future.microtask(() {
      ref.read(libraryControllerProvider.notifier).loadBooks();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final libraryState = ref.watch(libraryControllerProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(
          l10n.library,
          style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.settings, color: Theme.of(context).colorScheme.onSurface),
            onPressed: () {
              context.pushNamed(RouteNames.settings);
            },
            tooltip: l10n.settings,
          ),
        ],
      ),
      body: _buildBody(context, libraryState),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _importBook,
        icon: Icon(Icons.add, color: Theme.of(context).colorScheme.onPrimaryContainer),
        label: Text(
          l10n.importBook,
          style: TextStyle(color: Theme.of(context).colorScheme.onPrimaryContainer),
        ),
      ),
    );
  }

  Future<void> _openBook(LibraryBook book) async {
    await context.pushNamed(
      RouteNames.reader,
      pathParameters: {'bookId': book.id},
    );
    // Reading changed the book's progress.
    if (mounted) await ref.read(libraryControllerProvider.notifier).loadBooks();
  }

  Future<void> _importBook() async {
    final result = await ref.read(importControllerProvider).importBook();
    if (!mounted || result == null) return;

    if (result.isSuccess) {
      // The new book appearing in the library is the confirmation.
      await ref.read(libraryControllerProvider.notifier).loadBooks();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.error!.text(context.l10n))),
      );
    }
  }

  Widget _buildBody(BuildContext context, LibraryState state) {
    final l10n = context.l10n;
    // Refreshing keeps the books, and the scroll position, on screen.
    if (state.isLoading && state.books.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.hasError) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
          children: [
            Icon(Icons.error_outline, size: 64, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 16),
            Text(
              l10n.libraryLoadError,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.libraryLoadErrorHint,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
          ),
        ),
      );
    }

    if (state.books.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.menu_book, size: 64, color: Theme.of(context).colorScheme.onSurfaceVariant),
            const SizedBox(height: 16),
            Text(
              l10n.libraryEmpty,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.libraryEmptyHint,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      );
    }

    return BookGridView(
      books: state.books,
      onBookTap: _openBook,
    );
  }
}

/// Grid view for displaying books.
class BookGridView extends StatelessWidget {
  const BookGridView({super.key, required this.books, required this.onBookTap});

  final List<LibraryBook> books;
  final ValueChanged<LibraryBook> onBookTap;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(16.0),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: (MediaQuery.of(context).size.width ~/ 180).clamp(1, 10),
        childAspectRatio: 0.5,
        crossAxisSpacing: 16.0,
        mainAxisSpacing: 16.0,
      ),
      itemCount: books.length,
      itemBuilder: (context, index) {
        final book = books[index];
        return BookCard(book: book, onTap: () => onBookTap(book));
      },
    );
  }
}
