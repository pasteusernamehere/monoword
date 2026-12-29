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

    // Determine which theme to use based on theme family and mode
    ThemeData lightTheme;
    ThemeData darkTheme;

    switch (settings.themeFamily) {
      case 'Solarized':
        lightTheme = AppTheme.solarizedLight();
        darkTheme = AppTheme.solarizedDark();
        break;
      case 'Catppuccin':
        lightTheme = AppTheme.catppuccinLatte();
        darkTheme = AppTheme.catppuccinMocha();
        break;
      case 'Nord':
        // Nord is dark-only, use it for both (will be overridden by mode)
        lightTheme = AppTheme.nordDark();
        darkTheme = AppTheme.nordDark();
        break;
      case 'Gruvbox':
        lightTheme = AppTheme.gruvboxLight();
        darkTheme = AppTheme.gruvboxDark();
        break;
      case 'Dracula':
        // Dracula is dark-only, use it for both (will be overridden by mode)
        lightTheme = AppTheme.draculaDark();
        darkTheme = AppTheme.draculaDark();
        break;
      case 'Tokyo Night':
        // Tokyo Night is dark-only, use it for both (will be overridden by mode)
        lightTheme = AppTheme.tokyoNightDark();
        darkTheme = AppTheme.tokyoNightDark();
        break;
      case 'Rosé Pine':
        lightTheme = AppTheme.rosePineDawn();
        darkTheme = AppTheme.rosePineMain();
        break;
      case 'Default':
      default:
        lightTheme = AppTheme.light();
        darkTheme = AppTheme.dark();
        break;
    }

    return MaterialApp.router(
      title: 'MonoWord',
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
