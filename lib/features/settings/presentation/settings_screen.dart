import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/models/pause_config.dart';
import '../../../l10n/l10n.dart';
import '../application/settings_controller.dart';

/// Settings screen with all user-configurable options.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final settings = ref.watch(settingsControllerProvider);
    final controller = ref.read(settingsControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settings),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            // Go back to previous screen (not always library)
            context.pop();
          },
          tooltip: l10n.back,
        ),
      ),
      body: ListView(
        children: [
          _buildSection(context, l10n.sectionReadingSpeed, [
            _buildWpmSlider(context, settings, controller),
          ]),
          _buildSection(context, l10n.sectionAppearance, [
            _ChoiceTile(
              title: l10n.theme,
              value: settings.themeMode,
              choices: {
                for (final name in AppTheme.names)
                  name: switch (name) {
                    AppTheme.system => l10n.optionSystem,
                    'Light' => l10n.themeLight,
                    'Dark' => l10n.themeDark,
                    // The others are the names of published palettes.
                    _ => name,
                  },
              },
              onChanged: (value) =>
                  controller.update(settings.copyWith(themeMode: value)),
            ),
            _buildFontSizeSlider(context, settings, controller),
            _ChoiceTile(
              title: l10n.fontFamily,
              value: settings.fontFamily,
              choices: {
                'System': l10n.optionSystem,
                'Serif': l10n.fontSerif,
                'Sans-serif': l10n.fontSansSerif,
                'Monospace': l10n.fontMonospace,
              },
              onChanged: (value) =>
                  controller.update(settings.copyWith(fontFamily: value)),
            ),
          ]),
          _buildSection(context, l10n.sectionAdvanced, [
            ExpansionTile(
              title: Text(l10n.pauseMultipliers),
              children: [
                _buildMultiplierSliders(context, settings, controller),
              ],
            ),
            SwitchListTile(
              title: Text(l10n.autoResume),
              subtitle: Text(l10n.autoResumeHint),
              value: settings.autoResumeEnabled,
              onChanged: (value) =>
                  controller.update(settings.copyWith(autoResumeEnabled: value)),
            ),
            _ChoiceTile(
              title: l10n.screenOrientation,
              value: settings.screenOrientation,
              choices: {
                'System': l10n.optionSystem,
                'Portrait': l10n.orientationPortrait,
                'Landscape': l10n.orientationLandscape,
              },
              onChanged: (value) =>
                  controller.update(settings.copyWith(screenOrientation: value)),
            ),
            SwitchListTile(
              title: Text(l10n.keepScreenAwake),
              subtitle: Text(l10n.keepScreenAwakeHint),
              value: settings.keepScreenAwake,
              onChanged: (value) =>
                  controller.update(settings.copyWith(keepScreenAwake: value)),
            ),
          ]),
          _buildSection(context, l10n.sectionReset, [
            ListTile(
              leading: const Icon(Icons.restore),
              title: Text(l10n.resetToDefaults),
              subtitle: Text(l10n.resetToDefaultsHint),
              onTap: () => _showResetConfirmationDialog(context, controller),
            ),
          ]),
          _buildSection(context, l10n.sectionAbout, [
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: Text(l10n.aboutMonoWord),
              subtitle: Text(l10n.aboutMonoWordHint),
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
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(l10n.resetAllSettings),
          content: Text(l10n.resetWarning),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.reset),
            ),
          ],
        );
      },
    );

    if (confirmed == true && context.mounted) {
      await controller.resetToDefaults();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.settingsReset)),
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
    final l10n = context.l10n;
    return ListTile(
      title: Text(l10n.defaultWpm),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.wordsPerMinute(settings.defaultWpm)),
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
    final l10n = context.l10n;
    return ListTile(
      title: Text(l10n.fontSize),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.fontSizeValue(settings.fontSize)),
          Slider(
            value: settings.fontSize,
            min: 12,
            max: 48,
            divisions: 36,
            label: l10n.fontSizeValue(settings.fontSize),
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
    final l10n = context.l10n;
    final pauses = settings.pauses;
    void update(PauseConfig pauses) =>
        controller.update(settings.copyWith(pauses: pauses));

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildMultiplierSlider(
            context,
            l10n.pauseComma,
            pauses.comma,
            1.0,
            3.0,
            (value) => update(pauses.copyWith(comma: value)),
          ),
          _buildMultiplierSlider(
            context,
            l10n.pausePeriod,
            pauses.period,
            1.0,
            4.0,
            (value) => update(pauses.copyWith(period: value)),
          ),
          _buildMultiplierSlider(
            context,
            l10n.pauseQuestionMark,
            pauses.questionMark,
            1.0,
            4.0,
            (value) => update(pauses.copyWith(questionMark: value)),
          ),
          _buildMultiplierSlider(
            context,
            l10n.pauseExclamation,
            pauses.exclamation,
            1.0,
            4.0,
            (value) => update(pauses.copyWith(exclamation: value)),
          ),
          _buildMultiplierSlider(
            context,
            l10n.pauseSemicolon,
            pauses.semicolon,
            1.0,
            3.0,
            (value) => update(pauses.copyWith(semicolon: value)),
          ),
          _buildMultiplierSlider(
            context,
            l10n.pauseColon,
            pauses.colon,
            1.0,
            3.0,
            (value) => update(pauses.copyWith(colon: value)),
          ),
          _buildMultiplierSlider(
            context,
            l10n.pauseParagraph,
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
    BuildContext context,
    String label,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged,
  ) {
    // The label has its own line, since it is long in some languages.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label),
        Row(
          children: [
            Expanded(
              child: Slider(
                value: value,
                min: min,
                max: max,
                divisions: ((max - min) * 10).round(),
                label: context.l10n.multiplierValue(value),
                onChanged: onChanged,
              ),
            ),
            SizedBox(width: 50, child: Text(context.l10n.multiplierValue(value))),
          ],
        ),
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

  /// The stored values, which never change, with their labels.
  final Map<String, String> choices;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => ListTile(
        title: Text(title),
        // Below the title, since both may be too wide for one line.
        subtitle: DropdownButton<String>(
          value: value,
          isExpanded: true,
          items: [
            for (final MapEntry(key: choice, value: label) in choices.entries)
              DropdownMenuItem(value: choice, child: Text(label)),
          ],
          onChanged: (choice) => onChanged(choice!),
        ),
      );
}
