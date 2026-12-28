import 'package:flutter/services.dart' show rootBundle, SystemChrome, DeviceOrientation;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:icu_kit/icu_kit.dart';
import 'package:material_ui/material_ui.dart';

import 'app/router.dart';
import 'app/theme/app_theme.dart';
import 'features/settings/application/settings_controller.dart';

// Provider to hold the router instance so it persists across rebuilds
final routerProvider = Provider<GoRouter>((ref) {
  return createRouter();
});

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Support all device orientations (portrait and landscape)
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  // Initialize ICU4X with the lean binary, loading per-locale segmentation
  // data from assets/icu/*.postcard. The 'und' postcard carries the
  // locale-independent segmentation dictionaries; individual locales are
  // preloaded lazily when a book's language is first used.
  await IcuKit.init(
    data: IcuData.lazy(IcuDataSource.assets(load: rootBundle.load)),
  );
  await IcuKit.preloadLocale('und');

  runApp(const ProviderScope(child: MonoWordApp()));
}

class MonoWordApp extends ConsumerWidget {
  const MonoWordApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch the router provider so it persists across rebuilds
    final router = ref.watch(routerProvider);
    final settings = ref.watch(settingsControllerProvider);
    
    // Convert string theme mode to ThemeMode enum
    ThemeMode themeMode;
    switch (settings.themeMode) {
      case 'Light':
        themeMode = ThemeMode.light;
        break;
      case 'Dark':
        themeMode = ThemeMode.dark;
        break;
      case 'System':
      default:
        themeMode = ThemeMode.system;
        break;
    }

    return MaterialApp.router(
      title: 'MonoWord',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
