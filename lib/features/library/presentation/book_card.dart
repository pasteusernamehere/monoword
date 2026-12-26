import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/platform/providers.dart';
import '../application/library_controller.dart';

/// Card widget displaying a book in the library grid.
class BookCard extends ConsumerWidget {
  const BookCard({super.key, required this.book, required this.onTap});

  final LibraryBook book;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Cover image or placeholder - give it more space
            Expanded(
              flex: 4,
              child: Container(
                color: Theme.of(context).colorScheme.primaryContainer,
                child: book.coverImagePath != null
                    ? FutureBuilder<Uint8List?>(
                        future: _loadCoverImage(ref),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return _buildPlaceholder(context);
                          }
                          
                          final coverBytes = snapshot.data;
                          if (coverBytes != null && coverBytes.isNotEmpty) {
                            return Image.memory(
                              coverBytes,
                              fit: BoxFit.cover,
                              width: double.infinity,
                              height: double.infinity,
                              errorBuilder: (context, error, stackTrace) {
                                return _buildPlaceholder(context);
                              },
                            );
                          }
                          
                          return _buildPlaceholder(context);
                        },
                      )
                    : _buildPlaceholder(context),
              ),
            ),

            // Book info - less space needed
            Expanded(
              flex: 1,
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      book.title,
                      style: Theme.of(context).textTheme.titleSmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      book.author,
                      style: Theme.of(context).textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<Uint8List?> _loadCoverImage(WidgetRef ref) async {
    if (book.coverImagePath == null) return null;
    
    try {
      final storage = ref.read(documentStorageProvider);
      return await storage.loadDocument(book.coverImagePath!);
    } catch (e) {
      // Cover load failed, return null to show placeholder
      return null;
    }
  }

  Widget _buildPlaceholder(BuildContext context) {
    return Center(
      child: Icon(
        Icons.menu_book,
        size: 48,
        color: Theme.of(context).colorScheme.onPrimaryContainer,
      ),
    );
  }
}
