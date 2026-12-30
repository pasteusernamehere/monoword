import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../epub_import/application/import_controller.dart';
import '../../../app/router.dart';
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
    final libraryState = ref.watch(libraryControllerProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(
          'Library',
          style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.settings, color: Theme.of(context).colorScheme.onSurface),
            onPressed: () {
              context.pushNamed(RouteNames.settings);
            },
            tooltip: 'Settings',
          ),
        ],
      ),
      body: _buildBody(context, libraryState),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          // Import a book
          final importController = ref.read(importControllerProvider);
          
          try {
            final result = await importController.importBook();
            
            if (!context.mounted) return;
            
            if (result.isSuccess && result.book != null) {
              // Reload the library to show the new book
              await ref.read(libraryControllerProvider.notifier).loadBooks();
              
              // Note: No success toast - user can see the book in the library
            } else if (result.error != null) {
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(result.error!)),
              );
            }
          } catch (e) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Import failed: $e')),
              );
            }
          }
        },
        icon: Icon(Icons.add, color: Theme.of(context).colorScheme.onPrimaryContainer),
        label: Text(
          'Import Book',
          style: TextStyle(color: Theme.of(context).colorScheme.onPrimaryContainer),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, LibraryState state) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 16),
            Text(
              'Error loading library',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              state.error!,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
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
              'Your library is empty',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 8),
            Text(
              'Import an EPUB to get started',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      );
    }

    return BookGridView(
      books: state.books,
      onBookTap: (book) {
        // Navigate to reader screen (push onto stack so back button works)
        context.pushNamed(
          RouteNames.reader,
          pathParameters: {'bookId': book.id},
        );
      },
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
