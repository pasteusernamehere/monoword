import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/library/presentation/library_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/settings/presentation/about_screen.dart';
import '../features/reader/presentation/production_reader_screen.dart';
import '../features/bookmarks/presentation/bookmarks_list_screen.dart';
import '../features/reading_statistics/presentation/statistics_screen.dart';
import '../main.dart' show rootNavigatorKey;

/// Route name constants for navigation throughout the app.
class RouteNames {
  static const String library = 'library';
  static const String reader = 'reader';
  static const String settings = 'settings';
  static const String about = 'about';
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
/// - `/about` - About screen with app info and licenses
/// - `/statistics` - Reading statistics dashboard
GoRouter createRouter() {
  return GoRouter(
    initialLocation: '/',
    navigatorKey: rootNavigatorKey,
    errorBuilder: (context, state) => const ErrorScreen(),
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
        path: '/about',
        name: RouteNames.about,
        builder: (context, state) => const AboutScreen(),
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

/// Simple error screen shown when a route is not found.
class ErrorScreen extends StatelessWidget {
  const ErrorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Page Not Found'),
      ),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 64,
                color: Colors.grey,
              ),
              SizedBox(height: 16),
              Text(
                'The page you are looking for does not exist.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
