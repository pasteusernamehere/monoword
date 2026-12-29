import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/document_picker.dart';
import '../../../core/platform/providers.dart';

/// Test screen for exercising the document picker functionality.
///
/// This is a development/test screen to verify file picking works correctly.
class ImportTestScreen extends ConsumerStatefulWidget {
  const ImportTestScreen({super.key});

  @override
  ConsumerState<ImportTestScreen> createState() => _ImportTestScreenState();
}

class _ImportTestScreenState extends ConsumerState<ImportTestScreen> {
  String _status = 'Ready to import';
  PickedFile? _pickedFile;

  Future<void> _pickEpub() async {
    setState(() {
      _status = 'Opening file picker...';
    });

    try {
      final picker = ref.read(documentPickerProvider);
      final file = await picker.pickEpub();

      if (file == null) {
        setState(() {
          _status = 'No file selected';
          _pickedFile = null;
        });
        return;
      }

      setState(() {
        _pickedFile = file;
        _status =
            'Selected: ${file.name}\nSize: ${(file.bytes.length / 1024).toStringAsFixed(1)} KB';
      });
    } catch (e) {
      setState(() {
        _status = 'Error: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Import Test')),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton.icon(
              onPressed: _pickEpub,
              icon: const Icon(Icons.folder_open),
              label: const Text('Pick EPUB File'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  _status,
                  style: Theme.of(context).textTheme.bodyLarge,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            if (_pickedFile != null) ...[
              const SizedBox(height: 16),
              Card(
                color: Theme.of(context).colorScheme.secondaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      Icon(
                        Icons.check_circle,
                        color: Theme.of(context).colorScheme.secondary,
                        size: 48,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'File loaded successfully!',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
