import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/library/presentation/library_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/settings/presentation/about_screen.dart';
import '../features/settings/presentation/privacy_policy_screen.dart';
import '../features/reader/presentation/rsvp_reader_screen.dart';
import '../features/bookmarks/presentation/bookmarks_list_screen.dart';

/// The app's navigator, for dialogs that are not opened from a screen.
final rootNavigatorKey = GlobalKey<NavigatorState>();

/// Route name constants for navigation throughout the app.
class RouteNames {
  static const String library = 'library';
  static const String reader = 'reader';
  static const String settings = 'settings';
  static const String about = 'about';
  static const String privacyPolicy = 'privacyPolicy';
  static const String bookmarks = 'bookmarks';
}

/// Creates the app's GoRouter configuration.
///
/// Routes:
/// - `/` - Library (home screen)
/// - `/reader/:bookId` - RSVP Reader for a specific book
/// - `/bookmarks/:bookId` - Bookmarks of a book; pops with the tapped bookmark
/// - `/settings` - Application settings
/// - `/about` - About screen with app info and licenses
/// - `/privacy-policy` - The privacy policy
GoRouter createRouter() {
  return GoRouter(
    initialLocation: '/',
    navigatorKey: rootNavigatorKey,
    routes: [
      GoRoute(
        path: '/',
        name: RouteNames.library,
        builder: (context, state) => const LibraryScreen(),
      ),
      GoRoute(
        path: '/reader/:bookId',
        name: RouteNames.reader,
        builder: (context, state) =>
            RsvpReaderScreen(
          bookId: int.tryParse(state.pathParameters['bookId']!) ?? 0,
        ),
      ),
      GoRoute(
        path: '/bookmarks/:bookId',
        name: RouteNames.bookmarks,
        builder: (context, state) => BookmarksListScreen(
          bookId: int.tryParse(state.pathParameters['bookId']!) ?? 0,
        ),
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
        path: '/privacy-policy',
        name: RouteNames.privacyPolicy,
        builder: (context, state) => const PrivacyPolicyScreen(),
      ),
    ],
  );
}
