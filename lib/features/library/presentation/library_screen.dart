import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../epub_import/application/import_controller.dart';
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
      appBar: AppBar(
        title: const Text('Library'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.of(context).pushNamed('/settings');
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
            // Show loading indicator
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Select an EPUB file to import...')),
            );
            
            final result = await importController.importBook();
            
            if (!context.mounted) return;
            
            if (result.isSuccess && result.book != null) {
              // Reload the library to show the new book
              await ref.read(libraryControllerProvider.notifier).loadBooks();
              
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Imported: ${result.book!.title}')),
              );
            } else if (result.error != null) {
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
        icon: const Icon(Icons.add),
        label: const Text('Import Book'),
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
            Icon(Icons.error_outline, size: 64, color: Colors.red.shade300),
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
            Icon(Icons.menu_book, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              'Your library is empty',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 8),
            Text(
              'Import an EPUB to get started',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: Colors.grey.shade500),
            ),
          ],
        ),
      );
    }

    return BookGridView(
      books: state.books,
      onBookTap: (book) {
        // TODO: Navigate to reader in Task 3.6
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Opening ${book.title}')));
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
        crossAxisCount: MediaQuery.of(context).size.width ~/ 150,
        childAspectRatio: 0.6,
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
