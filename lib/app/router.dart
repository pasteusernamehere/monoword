import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../features/library/presentation/library_screen.dart';
import '../features/settings/presentation/settings_screen.dart';

/// Route name constants for navigation throughout the app.
class RouteNames {
  static const String library = 'library';
  static const String reader = 'reader';
  static const String settings = 'settings';
}

/// Creates the app's GoRouter configuration.
/// 
/// Routes:
/// - `/` - Library (home screen)
/// - `/reader/:bookId` - RSVP Reader for a specific book
/// - `/settings` - Application settings
GoRouter createRouter() {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        name: RouteNames.library,
        builder: (context, state) => const LibraryScreen(),
      ),
      GoRoute(
        path: '/reader/:bookId',
        name: RouteNames.reader,
        builder: (context, state) {
          final bookId = state.pathParameters['bookId']!;
          // Placeholder for reader screen - will be implemented in Phase 2
          return Scaffold(
            appBar: AppBar(title: Text('Reader - Book $bookId')),
            body: const Center(child: Text('Reader screen coming soon')),
          );
        },
      ),
      GoRoute(
        path: '/settings',
        name: RouteNames.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
}

/// Creates a test router for unit tests.
GoRouter createTestRouter() {
  return createRouter();
}
