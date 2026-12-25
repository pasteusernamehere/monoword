import 'package:material_ui/material_ui.dart';

import 'app/router.dart';
import 'app/theme/app_theme.dart';

void main() {
  runApp(const RSVPReaderApp());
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
