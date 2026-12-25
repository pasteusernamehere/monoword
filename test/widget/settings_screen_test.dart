import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:rsvp_reader/features/settings/presentation/settings_screen.dart';
import 'package:rsvp_reader/features/settings/application/settings_controller.dart';

void main() {
  group('SettingsScreen', () {
    testWidgets('displays app bar with title', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: SettingsScreen(),
          ),
        ),
      );

      expect(find.text('Settings'), findsOneWidget);
    });

    testWidgets('displays Reading Speed section', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: SettingsScreen(),
          ),
        ),
      );

      expect(find.text('Reading Speed'), findsOneWidget);
      expect(find.text('Default WPM'), findsOneWidget);
    });

    testWidgets('WPM slider is present and interactive', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: SettingsScreen(),
          ),
        ),
      );

      // Find the first slider (WPM)
      final sliders = find.byType(Slider);
      expect(sliders, findsWidgets);
      
      // Drag the first slider
      await tester.drag(sliders.first, const Offset(50, 0));
      await tester.pump();

      // Verify it still exists (no crash)
      expect(find.byType(Slider), findsWidgets);
    });
  });

  group('SettingsController', () {
    test('manages state correctly', () {
      final controller = SettingsController();
      
      // Test default values
      expect(controller.state.defaultWpm, equals(300));
      expect(controller.state.fontSize, equals(24.0));
      expect(controller.state.orpHighlightingEnabled, isTrue);

      // Change WPM
      controller.setDefaultWpm(450);
      expect(controller.state.defaultWpm, equals(450));

      // Change font size
      controller.setFontSize(32.0);
      expect(controller.state.fontSize, equals(32.0));

      // Toggle ORP
      controller.setOrpHighlighting(false);
      expect(controller.state.orpHighlightingEnabled, isFalse);
    });

    test('updates pause multipliers', () {
      final controller = SettingsController();
      
      controller.setPauseMultipliers(
        comma: 2.0,
        period: 3.0,
        paragraph: 4.0,
      );
      
      expect(controller.state.commaMultiplier, equals(2.0));
      expect(controller.state.periodMultiplier, equals(3.0));
      expect(controller.state.paragraphMultiplier, equals(4.0));
    });

    test('toggles boolean settings', () {
      final controller = SettingsController();
      
      controller.setAutoResume(false);
      expect(controller.state.autoResumeEnabled, isFalse);
      
      controller.setKeepScreenAwake(true);
      expect(controller.state.keepScreenAwake, isTrue);
      
      controller.setShowReaderControls(false);
      expect(controller.state.showReaderControls, isFalse);
    });
  });
}
