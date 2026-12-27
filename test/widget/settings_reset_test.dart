import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:rsvp_reader/core/storage/database.dart';
import 'package:rsvp_reader/core/storage/database_provider.dart';
import 'package:rsvp_reader/features/settings/application/settings_controller.dart';
import 'package:rsvp_reader/features/settings/presentation/settings_screen.dart';

void main() {
  group('Settings Reset to Defaults', () {
    testWidgets('reset button exists in settings screen', (WidgetTester tester) async {
      final db = AppDatabase.forTesting();
      
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
          ],
          child: const MaterialApp(home: SettingsScreen()),
        ),
      );

      await tester.pumpAndSettle();

      // Scroll to find the reset button (it's at the bottom of the list)
      await tester.scrollUntilVisible(
        find.text('Reset to Defaults'),
        500.0,
        scrollable: find.byType(Scrollable).first,
      );

      // Find the reset button
      expect(find.text('Reset to Defaults'), findsOneWidget);
      expect(find.byIcon(Icons.restore), findsOneWidget);

      await db.closeDatabase();
    });

    testWidgets('reset confirmation dialog appears', (WidgetTester tester) async {
      final db = AppDatabase.forTesting();
      
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
          ],
          child: const MaterialApp(home: SettingsScreen()),
        ),
      );

      await tester.pumpAndSettle();

      // Scroll to find the reset button
      await tester.scrollUntilVisible(
        find.text('Reset to Defaults'),
        500.0,
        scrollable: find.byType(Scrollable).first,
      );

      // Tap the reset button
      await tester.tap(find.text('Reset to Defaults'));
      await tester.pumpAndSettle();

      // Verify confirmation dialog appears
      expect(find.text('Reset All Settings'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      // Use findsWidgets since "Reset" appears in both title and button
      expect(find.text('Reset'), findsWidgets);

      await db.closeDatabase();
    });

    testWidgets('reset restores default values', (WidgetTester tester) async {
      final db = AppDatabase.forTesting();
      
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: SettingsScreen()),
        ),
      );

      await tester.pumpAndSettle();

      // Change some settings to non-default values
      final controller = container.read(settingsControllerProvider.notifier);
      controller.setDefaultWpm(500);
      controller.setFontSize(32.0);
      controller.setOrpHighlighting(false);
      
      await tester.pumpAndSettle();

      // Verify settings changed
      var state = container.read(settingsControllerProvider);
      expect(state.defaultWpm, equals(500));
      expect(state.fontSize, equals(32.0));
      expect(state.orpHighlightingEnabled, equals(false));

      // Reset to defaults
      await controller.resetToDefaults();
      await tester.pumpAndSettle();

      // Verify settings restored to defaults
      state = container.read(settingsControllerProvider);
      expect(state.defaultWpm, equals(300));
      expect(state.fontSize, equals(24.0));
      // Updated to default to OFF per user request (distraction-free reading)
      expect(state.orpHighlightingEnabled, equals(false));

      await db.closeDatabase();
    });

    testWidgets('reset persists to database', (WidgetTester tester) async {
      final db = AppDatabase.forTesting();
      
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
        ],
      );
      addTearDown(container.dispose);

      // Change a setting
      final controller = container.read(settingsControllerProvider.notifier);
      controller.setDefaultWpm(600);
      
      await tester.pumpAndSettle();

      // Verify it was saved
      var savedWpm = await db.getSetting('defaultWpm');
      expect(savedWpm, equals('600'));

      // Reset to defaults
      await controller.resetToDefaults();
      await tester.pumpAndSettle();

      // Verify default was persisted
      savedWpm = await db.getSetting('defaultWpm');
      expect(savedWpm, equals('300'));

      await db.closeDatabase();
    });

    testWidgets('cancel button does not reset settings', (WidgetTester tester) async {
      final db = AppDatabase.forTesting();
      
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: SettingsScreen()),
        ),
      );

      await tester.pumpAndSettle();

      // Change a setting
      final controller = container.read(settingsControllerProvider.notifier);
      controller.setDefaultWpm(700);
      
      await tester.pumpAndSettle();

      // Scroll to find the reset button
      await tester.scrollUntilVisible(
        find.text('Reset to Defaults'),
        500.0,
        scrollable: find.byType(Scrollable).first,
      );

      // Open reset dialog
      await tester.tap(find.text('Reset to Defaults'));
      await tester.pumpAndSettle();

      // Tap Cancel
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Verify setting was NOT reset
      final state = container.read(settingsControllerProvider);
      expect(state.defaultWpm, equals(700));

      await db.closeDatabase();
    });
  });
}