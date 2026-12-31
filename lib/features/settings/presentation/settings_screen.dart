import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/models/pause_config.dart';
import '../application/settings_controller.dart';

/// Settings screen with all user-configurable options.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final controller = ref.read(settingsControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            // Go back to previous screen (not always library)
            context.pop();
          },
          tooltip: 'Back',
        ),
      ),
      body: ListView(
        children: [
          _buildSection(context, 'Reading Speed', [
            _buildWpmSlider(context, settings, controller),
          ]),
          _buildSection(context, 'Appearance', [
            _ChoiceTile(
              title: 'Theme',
              value: settings.themeMode,
              choices: AppTheme.names,
              onChanged: (value) =>
                  controller.update(settings.copyWith(themeMode: value)),
            ),
            _buildFontSizeSlider(context, settings, controller),
            _ChoiceTile(
              title: 'Font Family',
              value: settings.fontFamily,
              choices: const ['System', 'Serif', 'Sans-serif', 'Monospace'],
              onChanged: (value) =>
                  controller.update(settings.copyWith(fontFamily: value)),
            ),
          ]),
          _buildSection(context, 'Advanced', [
            ExpansionTile(
              title: const Text('Pause Multipliers'),
              children: [
                _buildMultiplierSliders(context, settings, controller),
              ],
            ),
            SwitchListTile(
              title: const Text('Automatic Resume'),
              subtitle: const Text('Resume playback when returning to app'),
              value: settings.autoResumeEnabled,
              onChanged: (value) =>
                  controller.update(settings.copyWith(autoResumeEnabled: value)),
            ),
            _ChoiceTile(
              title: 'Screen Orientation',
              value: settings.screenOrientation,
              choices: const ['System', 'Portrait', 'Landscape'],
              onChanged: (value) =>
                  controller.update(settings.copyWith(screenOrientation: value)),
            ),
            SwitchListTile(
              title: const Text('Keep Screen Awake'),
              subtitle: const Text(
                'Prevent screen from sleeping during reading',
              ),
              value: settings.keepScreenAwake,
              onChanged: (value) =>
                  controller.update(settings.copyWith(keepScreenAwake: value)),
            ),
          ]),
          _buildSection(context, 'Reset', [
            ListTile(
              leading: const Icon(Icons.restore),
              title: const Text('Reset to Defaults'),
              subtitle: const Text('Restore all settings to their default values'),
              onTap: () => _showResetConfirmationDialog(context, controller),
            ),
          ]),
          _buildSection(context, 'About', [
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('About MonoWord'),
              subtitle: const Text('App information and open source licenses'),
              onTap: () => context.pushNamed(RouteNames.about),
            ),
          ]),
        ],
      ),
    );
  }

  Future<void> _showResetConfirmationDialog(
    BuildContext context,
    SettingsController controller,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Reset All Settings'),
          content: const Text(
            'This will restore all settings to their default values. '
            'This action cannot be undone.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Reset'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && context.mounted) {
      await controller.resetToDefaults();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Settings reset to defaults')),
        );
      }
    }
  }

  Widget _buildSection(
    BuildContext context,
    String title,
    List<Widget> children,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: Theme.of(context).colorScheme.primary),
          ),
        ),
        ...children,
      ],
    );
  }

  Widget _buildWpmSlider(
    BuildContext context,
    UserSettings settings,
    SettingsController controller,
  ) {
    return ListTile(
      title: const Text('Default WPM'),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${settings.defaultWpm} words per minute'),
          Slider(
            value: settings.defaultWpm.toDouble(),
            min: 100,
            max: 1000,
            divisions: 90,
            label: '${settings.defaultWpm}',
            onChanged: (value) => controller.update(
              settings.copyWith(defaultWpm: value.round()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFontSizeSlider(
    BuildContext context,
    UserSettings settings,
    SettingsController controller,
  ) {
    return ListTile(
      title: const Text('Font Size'),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${settings.fontSize.toStringAsFixed(1)} pt'),
          Slider(
            value: settings.fontSize,
            min: 12,
            max: 48,
            divisions: 36,
            label: settings.fontSize.toStringAsFixed(1),
            onChanged: (value) =>
                  controller.update(settings.copyWith(fontSize: value)),
          ),
        ],
      ),
    );
  }

  Widget _buildMultiplierSliders(
    BuildContext context,
    UserSettings settings,
    SettingsController controller,
  ) {
    final pauses = settings.pauses;
    void update(PauseConfig pauses) =>
        controller.update(settings.copyWith(pauses: pauses));

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildMultiplierSlider(
            'Comma',
            pauses.comma,
            1.0,
            3.0,
            (value) => update(pauses.copyWith(comma: value)),
          ),
          _buildMultiplierSlider(
            'Period',
            pauses.period,
            1.0,
            4.0,
            (value) => update(pauses.copyWith(period: value)),
          ),
          _buildMultiplierSlider(
            'Question Mark',
            pauses.questionMark,
            1.0,
            4.0,
            (value) => update(pauses.copyWith(questionMark: value)),
          ),
          _buildMultiplierSlider(
            'Exclamation',
            pauses.exclamation,
            1.0,
            4.0,
            (value) => update(pauses.copyWith(exclamation: value)),
          ),
          _buildMultiplierSlider(
            'Semicolon',
            pauses.semicolon,
            1.0,
            3.0,
            (value) => update(pauses.copyWith(semicolon: value)),
          ),
          _buildMultiplierSlider(
            'Colon',
            pauses.colon,
            1.0,
            3.0,
            (value) => update(pauses.copyWith(colon: value)),
          ),
          _buildMultiplierSlider(
            'Paragraph',
            pauses.paragraph,
            1.0,
            5.0,
            (value) => update(pauses.copyWith(paragraph: value)),
          ),
        ],
      ),
    );
  }

  Widget _buildMultiplierSlider(
    String label,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged,
  ) {
    return Row(
      children: [
        SizedBox(width: 120, child: Text(label)),
        Expanded(
          child: Slider(
            value: value,
            min: min,
            max: max,
            divisions: ((max - min) * 10).round(),
            label: '${value.toStringAsFixed(1)}x',
            onChanged: onChanged,
          ),
        ),
        SizedBox(width: 50, child: Text('${value.toStringAsFixed(1)}x')),
      ],
    );
  }

}

/// A setting with a fixed set of values.
class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.title,
    required this.value,
    required this.choices,
    required this.onChanged,
  });

  final String title;
  final String value;
  final List<String> choices;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => ListTile(
        title: Text(title),
        // Below the title, since both may be too wide for one line.
        subtitle: DropdownButton<String>(
          value: value,
          isExpanded: true,
          items: [
            for (final choice in choices)
              DropdownMenuItem(value: choice, child: Text(choice)),
          ],
          onChanged: (choice) => onChanged(choice!),
        ),
      );
}
