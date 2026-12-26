import 'package:go_router/go_router.dart';

import '../features/library/presentation/library_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/reader/presentation/production_reader_screen.dart';
import '../features/bookmarks/presentation/bookmarks_list_screen.dart';

/// Route name constants for navigation throughout the app.
class RouteNames {
  static const String library = 'library';
  static const String reader = 'reader';
  static const String settings = 'settings';
  static const String bookmarks = 'bookmarks';
}

/// Creates the app's GoRouter configuration.
///
/// Routes:
/// - `/` - Library (home screen)
/// - `/reader/:bookId` - RSVP Reader for a specific book
/// - `/bookmarks/:bookId` - Bookmarks list for a specific book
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
          return RsvpReaderScreen(bookId: bookId);
        },
      ),
      GoRoute(
        path: '/bookmarks/:bookId',
        name: RouteNames.bookmarks,
        builder: (context, state) {
          final bookId = state.pathParameters['bookId']!;
          return BookmarksListScreen(bookId: bookId);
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
