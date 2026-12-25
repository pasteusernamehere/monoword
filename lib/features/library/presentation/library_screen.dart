import 'package:flutter/material.dart';

/// Library screen - displays imported books in a grid or list view.
/// 
/// This is a placeholder implementation. Full implementation will include:
/// - Book covers, titles, and authors
/// - Reading progress indicators
/// - Search and sorting
/// - Grid/list layout toggle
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
            onPressed: () => Navigator.of(context).pushNamed('/settings'),
            tooltip: 'Settings',
          ),
        ],
      ),
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.menu_book,
              size: 64,
              color: Colors.grey,
            ),
            SizedBox(height: 16),
            Text(
              'Your library is empty',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            SizedBox(height: 8),
            Text(
              'Import an EPUB to get started',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          // TODO: Implement EPUB import in Phase 3
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Import feature coming in Phase 3')),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Import Book'),
      ),
    );
  }
}
