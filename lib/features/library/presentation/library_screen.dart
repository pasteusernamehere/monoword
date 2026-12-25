import 'package:material_ui/material_ui.dart';

import '../application/library_controller.dart';
import 'book_card.dart';

/// Library screen - displays imported books in a grid or list view.
/// 
/// This is the main home screen showing all books in the user's library.
class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
      body: _buildBody(context),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          // TODO: Navigate to import screen in Task 3.6
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Import feature coming soon')),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Import Book'),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    // For now, show empty state
    // TODO: Connect to LibraryController in Task 3.6
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.menu_book,
            size: 64,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            'Your library is empty',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.grey.shade600,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Import an EPUB to get started',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey.shade500,
                ),
          ),
        ],
      ),
    );
  }
}

/// Grid view for displaying books.
class BookGridView extends StatelessWidget {
  const BookGridView({
    super.key,
    required this.books,
    required this.onBookTap,
  });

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
        return BookCard(
          book: book,
          onTap: () => onBookTap(book),
        );
      },
    );
  }
}
