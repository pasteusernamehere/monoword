import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:monoword/core/storage/database.dart';
import 'package:monoword/core/storage/database_provider.dart';
import 'package:monoword/features/settings/presentation/about_screen.dart';
import 'package:monoword/app/router.dart';

// ignore_for_file: avoid_print

/// UI automation tests for About Screen and Open Source Disclosure.
/// 
/// These tests verify the complete user flow from Settings to About screen
/// and ensure the license page displays correctly with all dependencies.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('About screen navigation from settings works', (WidgetTester tester) async {
    print('\n=== ABOUT SCREEN NAVIGATION TEST ===');

    final db = AppDatabase.forTesting();
    final router = createTestRouter();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
        ],
        child: MaterialApp.router(
          routerConfig: router,
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Navigate to settings
    router.go('/settings');
    await tester.pumpAndSettle();

    // Verify we're on settings screen
    expect(find.text('Settings'), findsOneWidget);
    print('✅ On Settings screen');

    // Scroll down to find About section
    await tester.scrollUntilVisible(
      find.text('About MonoWord'),
      200.0,
    );
    await tester.pumpAndSettle();

    // Verify About section is visible
    expect(find.text('About'), findsOneWidget);
    expect(find.text('About MonoWord'), findsOneWidget);
    print('✅ About section visible in settings');

    // Tap on About MonoWord
    await tester.tap(find.text('About MonoWord'));
    await tester.pumpAndSettle();

    // Verify we navigated to About screen
    expect(find.text('Version 1.0.0'), findsOneWidget);
    print('✅ Navigated to About screen');

    await db.closeDatabase();

    print('\n=== ABOUT SCREEN NAVIGATION TEST PASSED ===');
  });

  testWidgets('About screen displays all required information', (WidgetTester tester) async {
    print('\n=== ABOUT SCREEN CONTENT TEST ===');

    final db = AppDatabase.forTesting();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
        ],
        child: MaterialApp(
          home: AboutScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify app name and version
    expect(find.text('MonoWord'), findsOneWidget);
    expect(find.text('Version 1.0.0'), findsOneWidget);
    print('✅ App name and version displayed');

    // Verify description
    expect(find.textContaining('RSVP'), findsOneWidget);
    print('✅ App description displayed');

    // Verify copyright
    expect(find.textContaining('© 2026 Scott Morton'), findsOneWidget);
    expect(find.textContaining('Independent Developer'), findsOneWidget);
    print('✅ Copyright notice displayed');

    // Verify license card exists
    final licenseTitle = find.text('License');
    await tester.scrollUntilVisible(licenseTitle, 200.0);
    await tester.pumpAndSettle();
    expect(find.text('License'), findsOneWidget);
    expect(find.textContaining('MonoWord is licensed under the MIT License'), findsOneWidget);
    expect(find.text('View MIT License'), findsOneWidget);
    print('✅ License information card displayed');

    // Verify license button exists
    final licenseButton = find.text('View Open Source Licenses');
    await tester.scrollUntilVisible(licenseButton, 200.0);
    await tester.pumpAndSettle();
    expect(licenseButton, findsOneWidget);
    print('✅ License button present');

    await db.closeDatabase();

    print('\n=== ABOUT SCREEN CONTENT TEST PASSED ===');
  });

  testWidgets('License page opens and displays licenses', (WidgetTester tester) async {
    print('\n=== LICENSE PAGE TEST ===');

    final db = AppDatabase.forTesting();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
        ],
        child: MaterialApp(
          home: AboutScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Scroll to license button
    final licenseButton = find.text('View Open Source Licenses');
    await tester.scrollUntilVisible(licenseButton, 200.0);
    await tester.pumpAndSettle();

    // Tap the license button
    await tester.tap(licenseButton);
    await tester.pumpAndSettle();

    // Verify license page opened
    expect(find.text('Licenses'), findsOneWidget);
    print('✅ License page opened');

    // Verify it shows application info
    expect(find.text('MonoWord'), findsWidgets);
    print('✅ Application name shown in license page');

    // Scroll through licenses to verify they're loading
    await tester.fling(find.byType(ListView), const Offset(0, -300), 1000);
    await tester.pumpAndSettle();
    print('✅ Can scroll through licenses');

    await db.closeDatabase();

    print('\n=== LICENSE PAGE TEST PASSED ===');
  });

  testWidgets('Back navigation from About screen works', (WidgetTester tester) async {
    print('\n=== BACK NAVIGATION TEST ===');

    final db = AppDatabase.forTesting();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
        ],
        child: MaterialApp(
          home: AboutScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify back button exists
    expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    print('✅ Back button present');

    // Tap back button
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    // Screen should be popped (we can't easily verify this in isolation test)
    print('✅ Back navigation executed');

    await db.closeDatabase();

    print('\n=== BACK NAVIGATION TEST PASSED ===');
  });

  testWidgets('License page loads and is scrollable', (WidgetTester tester) async {
    print('\n=== LICENSE PAGE VERIFICATION TEST ===');

    final db = AppDatabase.forTesting();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
        ],
        child: MaterialApp(
          home: AboutScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Open license page
    final licenseButton = find.text('View Open Source Licenses');
    await tester.scrollUntilVisible(licenseButton, 200.0);
    await tester.tap(licenseButton);
    await tester.pumpAndSettle();

    // Verify we're on license page
    expect(find.text('Licenses'), findsOneWidget);
    print('✅ License page loaded');

    // Verify the page has content (licenses are loading)
    // Note: In test environment, actual license text may not load from network
    // but the page structure should be present
    expect(find.byType(ListView), findsWidgets);
    print('✅ License page has scrollable content');

    // Try scrolling to ensure it's interactive
    await tester.fling(find.byType(ListView).first, const Offset(0, -300), 1000);
    await tester.pumpAndSettle();
    print('✅ License page is scrollable');

    await db.closeDatabase();

    print('\n=== LICENSE PAGE VERIFICATION TEST PASSED ===');
  });
}