import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/pause_config.dart';
import '../../../core/storage/database_provider.dart';

/// Everything the user can configure, with its default.
class UserSettings {
  const UserSettings({
    this.defaultWpm = 300,
    this.fontSize = 24,
    this.fontFamily = 'System',
    this.pauses = const PauseConfig(),
    this.autoResumeEnabled = true,
    this.screenOrientation = 'System',
    this.keepScreenAwake = true,
    this.themeMode = 'System',
  });

  /// Reads stored values, using the default where one is missing or
  /// unreadable.
  factory UserSettings.fromStored(Map<String, String> stored) {
    const defaults = UserSettings();
    double number(String key, num fallback) =>
        double.tryParse(stored[key] ?? '') ?? fallback.toDouble();
    bool flag(String key, bool fallback) =>
        bool.tryParse(stored[key] ?? '') ?? fallback;

    final pauses = defaults.pauses;
    return UserSettings(
      defaultWpm: number('defaultWpm', defaults.defaultWpm).round(),
      fontSize: number('fontSize', defaults.fontSize),
      fontFamily: stored['fontFamily'] ?? defaults.fontFamily,
      pauses: PauseConfig(
        comma: number('commaMultiplier', pauses.comma),
        period: number('periodMultiplier', pauses.period),
        questionMark: number('questionMarkMultiplier', pauses.questionMark),
        exclamation: number('exclamationMultiplier', pauses.exclamation),
        semicolon: number('semicolonMultiplier', pauses.semicolon),
        colon: number('colonMultiplier', pauses.colon),
        paragraph: number('paragraphMultiplier', pauses.paragraph),
      ),
      autoResumeEnabled: flag('autoResumeEnabled', defaults.autoResumeEnabled),
      screenOrientation:
          stored['screenOrientation'] ?? defaults.screenOrientation,
      keepScreenAwake: flag('keepScreenAwake', defaults.keepScreenAwake),
      themeMode: stored['themeMode'] ?? defaults.themeMode,
    );
  }

  final int defaultWpm;
  final double fontSize;
  final String fontFamily;
  final PauseConfig pauses;
  final bool autoResumeEnabled;
  final String screenOrientation;
  final bool keepScreenAwake;

  /// A name from `AppTheme.names`.
  final String themeMode;

  /// The values as stored in the database; see [UserSettings.fromStored].
  Map<String, String> toStored() => {
        'defaultWpm': '$defaultWpm',
        'fontSize': '$fontSize',
        'fontFamily': fontFamily,
        'commaMultiplier': '${pauses.comma}',
        'periodMultiplier': '${pauses.period}',
        'questionMarkMultiplier': '${pauses.questionMark}',
        'exclamationMultiplier': '${pauses.exclamation}',
        'semicolonMultiplier': '${pauses.semicolon}',
        'colonMultiplier': '${pauses.colon}',
        'paragraphMultiplier': '${pauses.paragraph}',
        'autoResumeEnabled': '$autoResumeEnabled',
        'screenOrientation': screenOrientation,
        'keepScreenAwake': '$keepScreenAwake',
        'themeMode': themeMode,
      };

  UserSettings copyWith({
    int? defaultWpm,
    double? fontSize,
    String? fontFamily,
    PauseConfig? pauses,
    bool? autoResumeEnabled,
    String? screenOrientation,
    bool? keepScreenAwake,
    String? themeMode,
  }) =>
      UserSettings(
        defaultWpm: defaultWpm ?? this.defaultWpm,
        fontSize: fontSize ?? this.fontSize,
        fontFamily: fontFamily ?? this.fontFamily,
        pauses: pauses ?? this.pauses,
        autoResumeEnabled: autoResumeEnabled ?? this.autoResumeEnabled,
        screenOrientation: screenOrientation ?? this.screenOrientation,
        keepScreenAwake: keepScreenAwake ?? this.keepScreenAwake,
        themeMode: themeMode ?? this.themeMode,
      );
}

/// Holds the user's settings and stores every change.
class SettingsController extends Notifier<UserSettings> {
  @override
  UserSettings build() {
    _load();
    return const UserSettings();
  }

  Future<void> _load() async {
    final stored = await ref.read(databaseProvider).getSettings();
    // The provider may have been disposed meanwhile; writing to `state`
    // afterwards throws.
    if (ref.mounted) state = UserSettings.fromStored(stored);
  }

  /// Applies [settings] at once and stores what changed.
  Future<void> update(UserSettings settings) {
    final previous = state.toStored();
    state = settings;
    return ref.read(databaseProvider).saveSettings({
      for (final MapEntry(:key, :value) in settings.toStored().entries)
        if (previous[key] != value) key: value,
    });
  }

  Future<void> resetToDefaults() => update(const UserSettings());
}

/// Provider for the settings controller.
final settingsControllerProvider =
    NotifierProvider<SettingsController, UserSettings>(SettingsController.new);
