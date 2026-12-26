import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/platform/providers.dart';
import '../application/library_controller.dart';

/// Card widget displaying a book in the library grid.
class BookCard extends ConsumerStatefulWidget {
  const BookCard({super.key, required this.book, required this.onTap});

  final LibraryBook book;
  final VoidCallback onTap;

  @override
  ConsumerState<BookCard> createState() => _BookCardState();
}

class _BookCardState extends ConsumerState<BookCard> {
  Uint8List? _coverBytes;
  bool _isLoadingCover = false;

  @override
  void initState() {
    super.initState();
    _loadCoverImage();
  }

  Future<void> _loadCoverImage() async {
    if (widget.book.coverImagePath == null) return;
    
    setState(() {
      _isLoadingCover = true;
    });
    
    try {
      final storage = ref.read(documentStorageProvider);
      final bytes = await storage.loadDocument(widget.book.coverImagePath!);
      
      if (mounted) {
        setState(() {
          _coverBytes = bytes;
          _isLoadingCover = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingCover = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: widget.onTap,
        onLongPress: () => _showBookOptions(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Cover image or placeholder - give it more space
            Expanded(
              flex: 3,
              child: Container(
                color: Theme.of(context).colorScheme.primaryContainer,
                child: _buildCoverImage(context),
              ),
            ),

            // Book info - less space needed
            Flexible(
              child: Padding(
                padding: const EdgeInsets.all(6.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.book.title,
                      style: Theme.of(context).textTheme.titleSmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.book.author,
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

  Widget _buildCoverImage(BuildContext context) {
    // Show loading indicator while loading
    if (_isLoadingCover) {
      return Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(
              Theme.of(context).colorScheme.onPrimaryContainer,
            ),
          ),
        ),
      );
    }
    
    // Show cover image if loaded
    if (_coverBytes != null && _coverBytes!.isNotEmpty) {
      return Image.memory(
        _coverBytes!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (context, error, stackTrace) {
          return _buildPlaceholder(context);
        },
      );
    }
    
    // Show placeholder if no cover or failed to load
    return _buildPlaceholder(context);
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

  void _showBookOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.delete),
                title: const Text('Remove from Library'),
                onTap: () async {
                  Navigator.of(context).pop();
                  // Show confirmation dialog
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (BuildContext context) {
                      return AlertDialog(
                        title: const Text('Remove Book'),
                        content: Text('Are you sure you want to remove "${widget.book.title}" from your library?'),
                        actions: <Widget>[
                          TextButton(
                            child: const Text('Cancel'),
                            onPressed: () => Navigator.of(context).pop(false),
                          ),
                          TextButton(
                            child: const Text('Remove'),
                            onPressed: () => Navigator.of(context).pop(true),
                          ),
                        ],
                      );
                    },
                  );
                  
                  if (confirmed == true) {
                    // Remove the book
                    await ref.read(libraryControllerProvider.notifier).removeBook(widget.book.id);
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
