import 'package:flutter/services.dart' show rootBundle, SystemChrome, DeviceOrientation;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:icu_kit/icu_kit.dart';
import 'package:material_ui/material_ui.dart';

import 'app/router.dart';
import 'app/theme/app_theme.dart';
import 'features/settings/application/settings_controller.dart';
import 'features/epub_import/application/share_import_controller.dart';
import 'features/epub_import/presentation/share_import_dialog.dart';

// Global navigator key for showing dialogs from anywhere
final rootNavigatorKey = GlobalKey<NavigatorState>();

// Provider to hold the router instance so it persists across rebuilds
final routerProvider = Provider<GoRouter>((ref) {
  return createRouter();
});

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Initialize ICU4X with the lean binary, loading per-locale segmentation
    // data from assets/icu/*.postcard. The 'und' postcard carries the
    // locale-independent segmentation dictionaries; individual locales are
    // preloaded lazily when a book's language is first used.
    await IcuKit.init(
      data: IcuData.lazy(IcuDataSource.assets(load: rootBundle.load)),
    );
    await IcuKit.preloadLocale('und');
  } catch (e, stackTrace) {
    // Log initialization errors but continue running
    debugPrint('Initialization error: $e');
    debugPrint('Stack trace: $stackTrace');
  }

  runApp(const ProviderScope(child: MonoWordApp()));
}

/// The orientations allowed by the "Screen Orientation" setting.
///
/// Until a setting is applied the platform default is used, which already
/// allows every orientation.
List<DeviceOrientation> preferredOrientations(String setting) =>
    switch (setting) {
      'Portrait' => const [
          DeviceOrientation.portraitUp,
          DeviceOrientation.portraitDown,
        ],
      'Landscape' => const [
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ],
      _ => DeviceOrientation.values,
    };

class MonoWordApp extends ConsumerWidget {
  const MonoWordApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch the router provider so it persists across rebuilds
    final router = ref.watch(routerProvider);
    final settings = ref.watch(settingsControllerProvider);

    ref.listen(
      settingsControllerProvider.select((s) => s.screenOrientation),
      (_, setting) => SystemChrome.setPreferredOrientations(
        preferredOrientations(setting),
      ),
    );
    
    // Determine theme based on unified theme selection
    ThemeData lightTheme;
    ThemeData darkTheme;
    ThemeMode themeMode;

    switch (settings.themeMode) {
      case 'Light':
        lightTheme = AppTheme.light();
        darkTheme = AppTheme.dark();
        themeMode = ThemeMode.light;
        break;
      case 'Dark':
        lightTheme = AppTheme.light();
        darkTheme = AppTheme.dark();
        themeMode = ThemeMode.dark;
        break;
      case 'Solarized Light':
        lightTheme = AppTheme.solarizedLight();
        darkTheme = AppTheme.solarizedDark();
        themeMode = ThemeMode.light;
        break;
      case 'Solarized Dark':
        lightTheme = AppTheme.solarizedLight();
        darkTheme = AppTheme.solarizedDark();
        themeMode = ThemeMode.dark;
        break;
      case 'Catppuccin Latte':
        lightTheme = AppTheme.catppuccinLatte();
        darkTheme = AppTheme.catppuccinMocha();
        themeMode = ThemeMode.light;
        break;
      case 'Catppuccin Mocha':
        lightTheme = AppTheme.catppuccinLatte();
        darkTheme = AppTheme.catppuccinMocha();
        themeMode = ThemeMode.dark;
        break;
      case 'Nord':
        // Nord is dark-only
        lightTheme = AppTheme.nordDark();
        darkTheme = AppTheme.nordDark();
        themeMode = ThemeMode.dark;
        break;
      case 'Gruvbox Light':
        lightTheme = AppTheme.gruvboxLight();
        darkTheme = AppTheme.gruvboxDark();
        themeMode = ThemeMode.light;
        break;
      case 'Gruvbox Dark':
        lightTheme = AppTheme.gruvboxLight();
        darkTheme = AppTheme.gruvboxDark();
        themeMode = ThemeMode.dark;
        break;
      case 'Dracula':
        // Dracula is dark-only
        lightTheme = AppTheme.draculaDark();
        darkTheme = AppTheme.draculaDark();
        themeMode = ThemeMode.dark;
        break;
      case 'Tokyo Night':
        // Tokyo Night is dark-only
        lightTheme = AppTheme.tokyoNightDark();
        darkTheme = AppTheme.tokyoNightDark();
        themeMode = ThemeMode.dark;
        break;
      case 'Rosé Pine Dawn':
        lightTheme = AppTheme.rosePineDawn();
        darkTheme = AppTheme.rosePineMain();
        themeMode = ThemeMode.light;
        break;
      case 'Rosé Pine Main':
        lightTheme = AppTheme.rosePineDawn();
        darkTheme = AppTheme.rosePineMain();
        themeMode = ThemeMode.dark;
        break;
      case 'System':
      default:
        lightTheme = AppTheme.light();
        darkTheme = AppTheme.dark();
        themeMode = ThemeMode.system;
        break;
    }

    return MaterialApp.router(
      title: 'MonoWord',
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: themeMode,
      routerConfig: router,
      builder: (context, child) {
        // Wrap with ShareImportListener to handle shared files
        // This must be inside MaterialApp but the listener uses PostFrameCallback
        return ShareImportListener(child: child!);
      },
    );
  }
}

/// Widget that listens for share import events and shows the dialog.
///
/// Uses PostFrameCallback and rootNavigatorKey to defer dialog showing 
/// until after the first frame, ensuring the Navigator is available.
class ShareImportListener extends ConsumerStatefulWidget {
  const ShareImportListener({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ShareImportListener> createState() => _ShareImportListenerState();
}

class _ShareImportListenerState extends ConsumerState<ShareImportListener> {
  bool _dialogShown = false;
  BuildContext? _dialogContext;

  @override
  void initState() {
    super.initState();
    
    // Listen for share import state changes
    ref.listenManual<ShareImportState>(
      shareImportControllerProvider,
      (previous, next) {
        if (next.showConfirmationDialog && !_dialogShown) {
          _dialogShown = true;
          
          // Defer dialog until after the frame is complete
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && rootNavigatorKey.currentState != null) {
              showDialog(
                context: rootNavigatorKey.currentContext!,
                barrierDismissible: false,
                builder: (context) {
                  _dialogContext = context;
                  return const ShareImportDialog();
                },
              ).then((_) {
                // Reset flag when dialog is dismissed
                _dialogShown = false;
                _dialogContext = null;
              });
            }
          });
        } else if (!next.showConfirmationDialog && _dialogShown && _dialogContext != null) {
          // Dialog should be closed but isn't - pop it
          Navigator.of(_dialogContext!).pop();
          _dialogShown = false;
          _dialogContext = null;
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
