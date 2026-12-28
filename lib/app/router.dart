import 'package:go_router/go_router.dart';

import '../features/library/presentation/library_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/reader/presentation/production_reader_screen.dart';
import '../features/bookmarks/presentation/bookmarks_list_screen.dart';
import '../features/reading_statistics/presentation/statistics_screen.dart';

/// Route name constants for navigation throughout the app.
class RouteNames {
  static const String library = 'library';
  static const String reader = 'reader';
  static const String settings = 'settings';
  static const String bookmarks = 'bookmarks';
  static const String statistics = 'statistics';
}

/// Creates the app's GoRouter configuration.
///
/// Routes:
/// - `/` - Library (home screen)
/// - `/reader/:bookId` - RSVP Reader for a specific book
/// - `/bookmarks/:bookId` - Bookmarks list for a specific book
/// - `/settings` - Application settings
/// - `/statistics` - Reading statistics dashboard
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
          // Extract optional bookmark position from query parameters
          final chapterIndex = state.uri.queryParameters['chapter'];
          final wordIndex = state.uri.queryParameters['word'];
          
          return RsvpReaderScreen(
            bookId: bookId,
            initialChapterIndex: chapterIndex != null ? int.tryParse(chapterIndex) : null,
            initialWordIndex: wordIndex != null ? int.tryParse(wordIndex) : null,
          );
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
      GoRoute(
        path: '/statistics',
        name: RouteNames.statistics,
        builder: (context, state) => const StatisticsScreen(),
      ),
    ],
  );
}

/// Creates a test router for unit tests.
GoRouter createTestRouter() {
  return createRouter();
}
