import 'package:flutter/material.dart';

/// Settings screen - user preferences and application configuration.
/// 
/// This is a placeholder implementation. Full implementation will include:
/// - Default WPM and speed bounds
/// - Font size and family
/// - ORP highlighting toggle
/// - Theme selection (light/dark/system)
/// - Keep screen awake
/// - Automatic resume
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.speed),
            title: const Text('Default Reading Speed'),
            subtitle: const Text('300 WPM'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Settings coming in Phase 4')),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.text_fields),
            title: const Text('Font Settings'),
            subtitle: const Text('Size, family, and styling'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Settings coming in Phase 4')),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.color_lens),
            title: const Text('Theme'),
            subtitle: const Text('Light, dark, or system'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Settings coming in Phase 4')),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.info),
            title: const Text('About'),
            subtitle: const Text('RSVP Reader v0.1.0'),
            onTap: () {
              showAboutDialog(
                context: context,
                applicationName: 'RSVP Reader',
                applicationVersion: '0.1.0',
                applicationLegalese: '© 2026 RSVP Reader',
              );
            },
          ),
        ],
      ),
    );
  }
}
