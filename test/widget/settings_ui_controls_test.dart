import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:rsvp_reader/core/storage/database.dart';
import 'package:rsvp_reader/core/storage/database_provider.dart';
import 'package:rsvp_reader/features/settings/presentation/settings_screen.dart';

/// Tests for all UI controls in the settings screen.
///
/// Verifies that every setting has a working UI control.
void main() {
  Widget wrapWithMaterialApp(Widget child) {
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(AppDatabase.forTesting()),
      ],
      child: MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('en', 'US')],
        home: child,
      ),
    );
  }

  group('Settings Screen - UI Controls Present', () {
    testWidgets('settings screen loads successfully', (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithMaterialApp(const SettingsScreen()));
      await tester.pumpAndSettle();

      // Verify the screen loaded.
      expect(find.text('Settings'), findsOneWidget);
      expect(find.byType(ListView), findsOneWidget);
    });

    testWidgets('Reading Speed section has WPM controls', 
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithMaterialApp(const SettingsScreen()));
      await tester.pumpAndSettle();

      // Verify Reading Speed section exists.
      expect(find.text('Reading Speed'), findsOneWidget);
      expect(find.text('Default WPM'), findsOneWidget);
      expect(find.byType(Slider), findsWidgets);
    });

    testWidgets('Appearance section has theme and font controls',
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithMaterialApp(const SettingsScreen()));
      await tester.pumpAndSettle();

      // Scroll to Appearance section.
      await tester.scrollUntilVisible(find.text('Appearance'), 100);
      await tester.pumpAndSettle();

      // Verify Appearance section exists with controls.
      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Theme'), findsOneWidget);
      expect(find.byType(DropdownButton<String>), findsWidgets);
    });

    testWidgets('ORP Settings section has highlighting toggle',
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithMaterialApp(const SettingsScreen()));
      await tester.pumpAndSettle();

      // Scroll to ORP Settings section.
      await tester.scrollUntilVisible(find.text('ORP Highlighting'), 100);
      await tester.pumpAndSettle();

      // Verify ORP highlighting toggle exists.
      expect(find.text('ORP Highlighting'), findsOneWidget);
      expect(find.byType(SwitchListTile), findsWidgets);
    });

    testWidgets('Advanced section has pause multipliers',
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithMaterialApp(const SettingsScreen()));
      await tester.pumpAndSettle();

      // Scroll to Advanced section.
      await tester.scrollUntilVisible(find.text('Pause Multipliers'), 100);
      await tester.pumpAndSettle();

      // Verify Pause Multipliers exists.
      expect(find.text('Pause Multipliers'), findsOneWidget);
    });

    testWidgets('Advanced section has automatic resume toggle',
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithMaterialApp(const SettingsScreen()));
      await tester.pumpAndSettle();

      // Scroll to find it.
      await tester.scrollUntilVisible(find.text('Automatic Resume'), 100);
      await tester.pumpAndSettle();

      // Verify it exists.
      expect(find.text('Automatic Resume'), findsOneWidget);
    });

    testWidgets('Advanced section has screen orientation dropdown',
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithMaterialApp(const SettingsScreen()));
      await tester.pumpAndSettle();

      // Scroll to find it.
      await tester.scrollUntilVisible(find.text('Screen Orientation'), 100);
      await tester.pumpAndSettle();

      // Verify it exists.
      expect(find.text('Screen Orientation'), findsOneWidget);
    });

    testWidgets('Advanced section has keep screen awake toggle',
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithMaterialApp(const SettingsScreen()));
      await tester.pumpAndSettle();

      // Scroll to find it.
      await tester.scrollUntilVisible(find.text('Keep Screen Awake'), 100);
      await tester.pumpAndSettle();

      // Verify it exists.
      expect(find.text('Keep Screen Awake'), findsOneWidget);
    });

    testWidgets('Advanced section has show reader controls toggle',
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithMaterialApp(const SettingsScreen()));
      await tester.pumpAndSettle();

      // Scroll to find it.
      await tester.scrollUntilVisible(find.text('Show Reader Controls'), 100);
      await tester.pumpAndSettle();

      // Verify it exists.
      expect(find.text('Show Reader Controls'), findsOneWidget);
    });

    testWidgets('Reset section has reset button',
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithMaterialApp(const SettingsScreen()));
      await tester.pumpAndSettle();

      // Scroll to find it.
      await tester.scrollUntilVisible(find.text('Reset to Defaults'), 100);
      await tester.pumpAndSettle();

      // Verify it exists.
      expect(find.text('Reset to Defaults'), findsOneWidget);
    });

    testWidgets('color picker controls are present',
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithMaterialApp(const SettingsScreen()));
      await tester.pumpAndSettle();

      // Scroll to find color pickers.
      await tester.scrollUntilVisible(find.text('Background Color'), 100);
      await tester.pumpAndSettle();

      // Verify color picker tiles exist.
      expect(find.text('Background Color'), findsOneWidget);
      expect(find.text('Text Color'), findsOneWidget);
    });
  });

  group('Settings Screen - Interaction', () {
    testWidgets('WPM slider can be dragged', (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithMaterialApp(const SettingsScreen()));
      await tester.pumpAndSettle();

      // Find the WPM slider.
      final wpmSlider = find.byType(Slider).first;

      // Drag the slider.
      await tester.drag(wpmSlider, const Offset(50, 0));
      await tester.pumpAndSettle();

      // Verify no crash and slider still exists.
      expect(find.text('Default WPM'), findsOneWidget);
    });

    testWidgets('theme dropdown can be opened', (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithMaterialApp(const SettingsScreen()));
      await tester.pumpAndSettle();

      // Find the theme dropdown.
      final dropdowns = find.byType(DropdownButton<String>);
      
      // Tap the first dropdown.
      await tester.tap(dropdowns.first);
      await tester.pumpAndSettle();

      // Verify dropdown opened (options should be visible).
      expect(find.text('Light'), findsWidgets);
      expect(find.text('Dark'), findsWidgets);
    });

    testWidgets('ORP highlighting toggle can be tapped',
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithMaterialApp(const SettingsScreen()));
      await tester.pumpAndSettle();

      // Scroll to find it.
      await tester.scrollUntilVisible(find.text('ORP Highlighting'), 100);
      await tester.pumpAndSettle();

      // Find the switch.
      final switches = find.byType(SwitchListTile);

      // Tap it.
      await tester.tap(switches.first);
      await tester.pumpAndSettle();

      // Verify no crash.
      expect(find.text('ORP Highlighting'), findsOneWidget);
    });

    testWidgets('reset button shows confirmation dialog',
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithMaterialApp(const SettingsScreen()));
      await tester.pumpAndSettle();

      // Scroll to find reset button.
      await tester.scrollUntilVisible(find.text('Reset to Defaults'), 100);
      await tester.pumpAndSettle();

      // Tap reset.
      await tester.tap(find.text('Reset to Defaults'));
      await tester.pumpAndSettle();

      // Verify confirmation dialog appeared.
      expect(find.text('Reset All Settings'), findsOneWidget);

      // Cancel the dialog.
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Verify dialog closed.
      expect(find.text('Reset All Settings'), findsNothing);
    });
  });
}