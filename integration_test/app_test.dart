import 'package:integration_test/integration_test.dart';

import '../test/flows/about_test.dart' as about;
import '../test/flows/bookmarks_test.dart' as bookmarks;
import '../test/flows/chapters_test.dart' as chapters;
import '../test/flows/languages_test.dart' as languages;
import '../test/flows/library_test.dart' as books;
import '../test/flows/reader_test.dart' as reader;
import '../test/flows/settings_test.dart' as settings;
import '../test/flows/share_test.dart' as share;
import '../test/flows/themes_test.dart' as themes;

/// Runs every user flow on a device, where fonts, sizes and frames are real.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  about.main();
  bookmarks.main();
  chapters.main();
  languages.main();
  books.main();
  reader.main();
  settings.main();
  share.main();
  themes.main();
}
