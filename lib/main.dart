import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:icu_kit/icu_kit.dart';
import 'package:material_ui/material_ui.dart';

import 'app/router.dart';
import 'app/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize ICU4X with the lean binary, loading per-locale segmentation
  // data from assets/icu/*.postcard. The 'und' postcard carries the
  // locale-independent segmentation dictionaries; individual locales are
  // preloaded lazily when a book's language is first used.
  await IcuKit.init(
    data: IcuData.lazy(IcuDataSource.assets(load: rootBundle.load)),
  );
  await IcuKit.preloadLocale('und');

  runApp(const ProviderScope(child: RSVPReaderApp()));
}

class RSVPReaderApp extends StatelessWidget {
  const RSVPReaderApp({super.key});

  @override
  Widget build(BuildContext context) {
    final router = createRouter();

    return MaterialApp.router(
      title: 'RSVP Reader',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      routerConfig: router,
    );
  }
}
