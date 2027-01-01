import 'dart:developer' as developer;

import 'package:flutter/services.dart' show DeviceOrientation, SystemChrome;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:icu_kit/icu_kit.dart';
import 'package:material_ui/material_ui.dart';

import 'app/router.dart';
import 'app/theme/app_theme.dart';
import 'features/settings/application/settings_controller.dart';
import 'features/epub_import/presentation/share_import_listener.dart';
import 'l10n/l10n.dart';

/// Keeps the router, and with it the current screen, across rebuilds.
final routerProvider = Provider<GoRouter>((ref) => createRouter());

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Splits languages written without spaces into words.
    await IcuKit.init();
  } catch (e, stackTrace) {
    // Only books in such languages need it; the rest of the app works.
    developer.log('ICU failed to load', error: e, stackTrace: stackTrace);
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

final _messengerKey = GlobalKey<ScaffoldMessengerState>();

class MonoWordApp extends ConsumerWidget {
  const MonoWordApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final settings = ref.watch(settingsControllerProvider);

    ref.listen(
      settingsControllerProvider.select((s) => s.screenOrientation),
      (_, setting) => SystemChrome.setPreferredOrientations(
        preferredOrientations(setting),
      ),
    );

    return MaterialApp.router(
      title: 'MonoWord',
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      localeListResolutionCallback: resolveLocale,
      theme: AppTheme.named(settings.themeMode, Brightness.light),
      darkTheme: AppTheme.named(settings.themeMode, Brightness.dark),
      routerConfig: router,
      scaffoldMessengerKey: _messengerKey,
      builder: (context, child) {
        return ShareImportListener(
          navigatorKey: rootNavigatorKey,
          messengerKey: _messengerKey,
          child: child!,
        );
      },
    );
  }
}
