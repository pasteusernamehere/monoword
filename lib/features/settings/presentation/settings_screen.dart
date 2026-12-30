import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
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
            _buildWpmBounds(context, settings, controller),
          ]),
          _buildSection(context, 'Appearance', [
            _buildThemeSelector(context, settings, controller),
            _buildFontSizeSlider(context, settings, controller),
            _buildFontFamilyDropdown(context, settings, controller),
          ]),
          _buildSection(context, 'ORP Settings', [
            SwitchListTile(
              title: const Text('ORP Highlighting'),
              subtitle: const Text('Highlight pivot point in words'),
              value: settings.orpHighlightingEnabled,
              onChanged: controller.setOrpHighlighting,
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
              onChanged: controller.setAutoResume,
            ),
            _buildScreenOrientationSelector(context, settings, controller),
            SwitchListTile(
              title: const Text('Keep Screen Awake'),
              subtitle: const Text(
                'Prevent screen from sleeping during reading',
              ),
              value: settings.keepScreenAwake,
              onChanged: controller.setKeepScreenAwake,
            ),
            SwitchListTile(
              title: const Text('Show Reader Controls'),
              subtitle: const Text('Display playback controls in reader'),
              value: settings.showReaderControls,
              onChanged: controller.setShowReaderControls,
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
            onChanged: (value) => controller.setDefaultWpm(value.round()),
          ),
        ],
      ),
    );
  }

  Widget _buildWpmBounds(
    BuildContext context,
    UserSettings settings,
    SettingsController controller,
  ) {
    return ListTile(
      title: const Text('WPM Bounds'),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Min: ${settings.minWpm}, Max: ${settings.maxWpm}'),
          Row(
            children: [
              Expanded(
                child: Slider(
                  value: settings.minWpm.toDouble(),
                  min: 50,
                  max: 500,
                  divisions: 45,
                  label: '${settings.minWpm}',
                  onChanged: (value) =>
                      controller.setWpmBounds(min: value.round()),
                ),
              ),
              Expanded(
                child: Slider(
                  value: settings.maxWpm.toDouble(),
                  min: 500,
                  max: 1500,
                  divisions: 100,
                  label: '${settings.maxWpm}',
                  onChanged: (value) =>
                      controller.setWpmBounds(max: value.round()),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildThemeSelector(
    BuildContext context,
    UserSettings settings,
    SettingsController controller,
  ) {
    return ListTile(
      title: const Text('Theme'),
      trailing: DropdownButton<String>(
        value: settings.themeMode,
        items: const [
          DropdownMenuItem(value: 'Catppuccin Latte', child: Text('Catppuccin Latte')),
          DropdownMenuItem(value: 'Catppuccin Mocha', child: Text('Catppuccin Mocha')),
          DropdownMenuItem(value: 'Dark', child: Text('Dark')),
          DropdownMenuItem(value: 'Dracula', child: Text('Dracula')),
          DropdownMenuItem(value: 'Gruvbox Dark', child: Text('Gruvbox Dark')),
          DropdownMenuItem(value: 'Gruvbox Light', child: Text('Gruvbox Light')),
          DropdownMenuItem(value: 'Light', child: Text('Light')),
          DropdownMenuItem(value: 'Nord', child: Text('Nord')),
          DropdownMenuItem(value: 'Rosé Pine Dawn', child: Text('Rosé Pine Dawn')),
          DropdownMenuItem(value: 'Rosé Pine Main', child: Text('Rosé Pine Main')),
          DropdownMenuItem(value: 'Solarized Dark', child: Text('Solarized Dark')),
          DropdownMenuItem(value: 'Solarized Light', child: Text('Solarized Light')),
          DropdownMenuItem(value: 'System', child: Text('System')),
          DropdownMenuItem(value: 'Tokyo Night', child: Text('Tokyo Night')),
        ],
        onChanged: (value) {
          if (value != null) controller.setThemeMode(value);
        },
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
            onChanged: controller.setFontSize,
          ),
        ],
      ),
    );
  }

  Widget _buildFontFamilyDropdown(
    BuildContext context,
    UserSettings settings,
    SettingsController controller,
  ) {
    return ListTile(
      title: const Text('Font Family'),
      trailing: DropdownButton<String>(
        value: settings.fontFamily,
        items: const [
          DropdownMenuItem(value: 'System', child: Text('System')),
          DropdownMenuItem(value: 'Serif', child: Text('Serif')),
          DropdownMenuItem(value: 'Sans-serif', child: Text('Sans-serif')),
          DropdownMenuItem(value: 'Monospace', child: Text('Monospace')),
        ],
        onChanged: (value) {
          if (value != null) controller.setFontFamily(value);
        },
      ),
    );
  }

  Widget _buildMultiplierSliders(
    BuildContext context,
    UserSettings settings,
    SettingsController controller,
  ) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildMultiplierSlider(
            'Comma',
            settings.commaMultiplier,
            1.0,
            3.0,
            (value) => controller.setPauseMultipliers(comma: value),
          ),
          _buildMultiplierSlider(
            'Period',
            settings.periodMultiplier,
            1.0,
            4.0,
            (value) => controller.setPauseMultipliers(period: value),
          ),
          _buildMultiplierSlider(
            'Question Mark',
            settings.questionMarkMultiplier,
            1.0,
            4.0,
            (value) => controller.setPauseMultipliers(questionMark: value),
          ),
          _buildMultiplierSlider(
            'Exclamation',
            settings.exclamationMultiplier,
            1.0,
            4.0,
            (value) => controller.setPauseMultipliers(exclamation: value),
          ),
          _buildMultiplierSlider(
            'Semicolon',
            settings.semicolonMultiplier,
            1.0,
            3.0,
            (value) => controller.setPauseMultipliers(semicolon: value),
          ),
          _buildMultiplierSlider(
            'Colon',
            settings.colonMultiplier,
            1.0,
            3.0,
            (value) => controller.setPauseMultipliers(colon: value),
          ),
          _buildMultiplierSlider(
            'Paragraph',
            settings.paragraphMultiplier,
            1.0,
            5.0,
            (value) => controller.setPauseMultipliers(paragraph: value),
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

  Widget _buildScreenOrientationSelector(
    BuildContext context,
    UserSettings settings,
    SettingsController controller,
  ) {
    return ListTile(
      title: const Text('Screen Orientation'),
      trailing: DropdownButton<String>(
        value: settings.screenOrientation,
        items: const [
          DropdownMenuItem(value: 'System', child: Text('System')),
          DropdownMenuItem(value: 'Portrait', child: Text('Portrait')),
          DropdownMenuItem(value: 'Landscape', child: Text('Landscape')),
        ],
        onChanged: (value) {
          if (value != null) controller.setScreenOrientation(value);
        },
      ),
    );
  }
}
