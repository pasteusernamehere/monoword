import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/color_schemes.dart';
import '../../../core/models/pause_config.dart';
import '../../../core/storage/database.dart';
import '../../../core/storage/database_provider.dart';

/// Represents all user-configurable settings.
class UserSettings {
  const UserSettings({
    this.defaultWpm = 300,
    this.minWpm = 100,
    this.maxWpm = 1000,
    this.fontSize = 24.0,
    this.fontFamily = 'System',
    // ORP highlighting defaults to OFF per user request
    this.orpHighlightingEnabled = false,
    this.commaMultiplier = 1.5,
    this.periodMultiplier = 2.0,
    this.questionMarkMultiplier = 2.0,
    this.exclamationMultiplier = 2.0,
    this.semicolonMultiplier = 1.75,
    this.colonMultiplier = 1.5,
    this.paragraphMultiplier = 3.0,
    this.autoResumeEnabled = true,
    this.screenOrientation = 'System',
    this.keepScreenAwake = false,
    this.showReaderControls = true,
    // Use standard Kindle-like colors: white background, black text
    // This matches the "look before" that user preferred
    this.backgroundColor = ReadingPresets.highContrastLight, // #FFFFFF (pure white)
    this.textColor = TextColors.highContrastDark, // #000000 (pure black)
    this.themeMode = 'System',
    this.themeFamily = 'Default',
  });

  final int defaultWpm;
  final int minWpm;
  final int maxWpm;
  final double fontSize;
  final String fontFamily;
  final bool orpHighlightingEnabled;
  final double commaMultiplier;
  final double periodMultiplier;
  final double questionMarkMultiplier;
  final double exclamationMultiplier;
  final double semicolonMultiplier;
  final double colonMultiplier;
  final double paragraphMultiplier;
  final bool autoResumeEnabled;
  final String screenOrientation;
  final bool keepScreenAwake;
  final bool showReaderControls;
  final String backgroundColor;
  final String textColor;
  final String themeMode;
  final String themeFamily;

  UserSettings copyWith({
    int? defaultWpm,
    int? minWpm,
    int? maxWpm,
    double? fontSize,
    String? fontFamily,
    bool? orpHighlightingEnabled,
    double? commaMultiplier,
    double? periodMultiplier,
    double? questionMarkMultiplier,
    double? exclamationMultiplier,
    double? semicolonMultiplier,
    double? colonMultiplier,
    double? paragraphMultiplier,
    bool? autoResumeEnabled,
    String? screenOrientation,
    bool? keepScreenAwake,
    bool? showReaderControls,
    String? backgroundColor,
    String? textColor,
    String? themeMode,
    String? themeFamily,
  }) {
    return UserSettings(
      defaultWpm: defaultWpm ?? this.defaultWpm,
      minWpm: minWpm ?? this.minWpm,
      maxWpm: maxWpm ?? this.maxWpm,
      fontSize: fontSize ?? this.fontSize,
      fontFamily: fontFamily ?? this.fontFamily,
      orpHighlightingEnabled:
          orpHighlightingEnabled ?? this.orpHighlightingEnabled,
      commaMultiplier: commaMultiplier ?? this.commaMultiplier,
      periodMultiplier: periodMultiplier ?? this.periodMultiplier,
      questionMarkMultiplier:
          questionMarkMultiplier ?? this.questionMarkMultiplier,
      exclamationMultiplier:
          exclamationMultiplier ?? this.exclamationMultiplier,
      semicolonMultiplier: semicolonMultiplier ?? this.semicolonMultiplier,
      colonMultiplier: colonMultiplier ?? this.colonMultiplier,
      paragraphMultiplier: paragraphMultiplier ?? this.paragraphMultiplier,
      autoResumeEnabled: autoResumeEnabled ?? this.autoResumeEnabled,
      screenOrientation: screenOrientation ?? this.screenOrientation,
      keepScreenAwake: keepScreenAwake ?? this.keepScreenAwake,
      showReaderControls: showReaderControls ?? this.showReaderControls,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      textColor: textColor ?? this.textColor,
      themeMode: themeMode ?? this.themeMode,
      themeFamily: themeFamily ?? this.themeFamily,
    );
  }
}

/// Controller for managing user settings.
class SettingsController extends Notifier<UserSettings> {
  @override
  UserSettings build() {
    _initializeAsync();
    return const UserSettings();
  }

  AppDatabase get _db => ref.watch(databaseProvider);

  /// Initialize settings asynchronously after construction.
  Future<void> _initializeAsync() async {
    await _loadSettings();
  }

  /// Load settings from the database.
  Future<void> _loadSettings() async {
    final settings = await _fetchSettings();
    // The provider may have been disposed while the queries were in flight;
    // writing to `state` afterwards throws under Riverpod 3.
    if (!ref.mounted) return;
    state = settings;
  }

  /// Helper to fetch and parse settings from the DB.
  Future<UserSettings> _fetchSettings() async {
    Future<String?> getS(String key) => _db.getSetting(key);

    return UserSettings(
      defaultWpm: int.tryParse(await getS('defaultWpm') ?? '300') ?? 300,
      minWpm: int.tryParse(await getS('minWpm') ?? '100') ?? 100,
      maxWpm: int.tryParse(await getS('maxWpm') ?? '1000') ?? 1000,
      fontSize: double.tryParse(await getS('fontSize') ?? '24.0') ?? 24.0,
      fontFamily: await getS('fontFamily') ?? 'System',
      orpHighlightingEnabled: (await getS('orpHighlightingEnabled') == 'true'),
      commaMultiplier:
          double.tryParse(await getS('commaMultiplier') ?? '1.5') ?? 1.5,
      periodMultiplier:
          double.tryParse(await getS('periodMultiplier') ?? '2.0') ?? 2.0,
      questionMarkMultiplier:
          double.tryParse(await getS('questionMarkMultiplier') ?? '2.0') ?? 2.0,
      exclamationMultiplier:
          double.tryParse(await getS('exclamationMultiplier') ?? '2.0') ?? 2.0,
      semicolonMultiplier:
          double.tryParse(await getS('semicolonMultiplier') ?? '1.75') ?? 1.75,
      colonMultiplier:
          double.tryParse(await getS('colonMultiplier') ?? '1.5') ?? 1.5,
      paragraphMultiplier:
          double.tryParse(await getS('paragraphMultiplier') ?? '3.0') ?? 3.0,
      autoResumeEnabled: (await getS('autoResumeEnabled') == 'true'),
      screenOrientation: await getS('screenOrientation') ?? 'System',
      keepScreenAwake: (await getS('keepScreenAwake') == 'true'),
      showReaderControls: (await getS('showReaderControls') == 'true'),
      backgroundColor: await getS('backgroundColor') ?? '#FFFFFF',
      textColor: await getS('textColor') ?? '#000000',
      themeMode: await getS('themeMode') ?? 'System',
      themeFamily: await getS('themeFamily') ?? 'Default',
    );
  }

  /// Update the default WPM.
  void setDefaultWpm(int wpm) {
    state = state.copyWith(defaultWpm: wpm);
    _saveSetting('defaultWpm', wpm.toString());
  }

  /// Update min/max WPM bounds.
  void setWpmBounds({int? min, int? max}) {
    if (min != null && max != null && min <= max) {
      state = state.copyWith(minWpm: min, maxWpm: max);
      _saveSetting('minWpm', min.toString());
      _saveSetting('maxWpm', max.toString());
    }
  }

  /// Update font size.
  void setFontSize(double size) {
    state = state.copyWith(fontSize: size);
    _saveSetting('fontSize', size.toString());
  }

  /// Update font family.
  void setFontFamily(String family) {
    state = state.copyWith(fontFamily: family);
    _saveSetting('fontFamily', family);
  }

  /// Toggle ORP highlighting.
  void setOrpHighlighting(bool enabled) {
    state = state.copyWith(orpHighlightingEnabled: enabled);
    _saveSetting('orpHighlightingEnabled', enabled.toString());
  }

  /// Update punctuation pause multipliers.
  void setPauseMultipliers({
    double? comma,
    double? period,
    double? questionMark,
    double? exclamation,
    double? semicolon,
    double? colon,
    double? paragraph,
  }) {
    state = state.copyWith(
      commaMultiplier: comma,
      periodMultiplier: period,
      questionMarkMultiplier: questionMark,
      exclamationMultiplier: exclamation,
      semicolonMultiplier: semicolon,
      colonMultiplier: colon,
      paragraphMultiplier: paragraph,
    );
    if (comma != null) _saveSetting('commaMultiplier', comma.toString());
    if (period != null) _saveSetting('periodMultiplier', period.toString());
    if (questionMark != null) {
      _saveSetting('questionMarkMultiplier', questionMark.toString());
    }
    if (exclamation != null) {
      _saveSetting('exclamationMultiplier', exclamation.toString());
    }
    if (semicolon != null) {
      _saveSetting('semicolonMultiplier', semicolon.toString());
    }
    if (colon != null) _saveSetting('colonMultiplier', colon.toString());
    if (paragraph != null) {
      _saveSetting('paragraphMultiplier', paragraph.toString());
    }
  }

  /// Toggle automatic resume.
  void setAutoResume(bool enabled) {
    state = state.copyWith(autoResumeEnabled: enabled);
    _saveSetting('autoResumeEnabled', enabled.toString());
  }

  /// Update screen orientation preference.
  void setScreenOrientation(String orientation) {
    state = state.copyWith(screenOrientation: orientation);
    _saveSetting('screenOrientation', orientation);
  }

  /// Toggle keep screen awake.
  void setKeepScreenAwake(bool enabled) {
    state = state.copyWith(keepScreenAwake: enabled);
    _saveSetting('keepScreenAwake', enabled.toString());
  }

  /// Toggle reader controls visibility.
  void setShowReaderControls(bool show) {
    state = state.copyWith(showReaderControls: show);
    _saveSetting('showReaderControls', show.toString());
  }

  /// Update background color.
  void setBackgroundColor(String color) {
    state = state.copyWith(backgroundColor: color);
    _saveSetting('backgroundColor', color);
  }

  /// Update text color.
  void setTextColor(String color) {
    state = state.copyWith(textColor: color);
    _saveSetting('textColor', color);
  }

  /// Update theme mode.
  void setThemeMode(String mode) {
    state = state.copyWith(themeMode: mode);
    _saveSetting('themeMode', mode);
  }

  /// Update theme family (Solarized, Catppuccin, Nord, etc.)
  void setThemeFamily(String family) {
    state = state.copyWith(themeFamily: family);
    _saveSetting('themeFamily', family);
  }

  /// Reset all settings to their default values.
  Future<void> resetToDefaults() async {
    const defaults = UserSettings();
    
    // Update the state with defaults
    state = defaults;
    
    // Persist all default values to database
    await _saveSetting('defaultWpm', defaults.defaultWpm.toString());
    await _saveSetting('minWpm', defaults.minWpm.toString());
    await _saveSetting('maxWpm', defaults.maxWpm.toString());
    await _saveSetting('fontSize', defaults.fontSize.toString());
    await _saveSetting('fontFamily', defaults.fontFamily);
    await _saveSetting('orpHighlightingEnabled', defaults.orpHighlightingEnabled.toString());
    await _saveSetting('commaMultiplier', defaults.commaMultiplier.toString());
    await _saveSetting('periodMultiplier', defaults.periodMultiplier.toString());
    await _saveSetting('questionMarkMultiplier', defaults.questionMarkMultiplier.toString());
    await _saveSetting('exclamationMultiplier', defaults.exclamationMultiplier.toString());
    await _saveSetting('semicolonMultiplier', defaults.semicolonMultiplier.toString());
    await _saveSetting('colonMultiplier', defaults.colonMultiplier.toString());
    await _saveSetting('paragraphMultiplier', defaults.paragraphMultiplier.toString());
    await _saveSetting('autoResumeEnabled', defaults.autoResumeEnabled.toString());
    await _saveSetting('screenOrientation', defaults.screenOrientation);
    await _saveSetting('keepScreenAwake', defaults.keepScreenAwake.toString());
    await _saveSetting('showReaderControls', defaults.showReaderControls.toString());
    await _saveSetting('backgroundColor', defaults.backgroundColor);
    await _saveSetting('textColor', defaults.textColor);
    await _saveSetting('themeMode', defaults.themeMode);
    await _saveSetting('themeFamily', defaults.themeFamily);
  }

  /// Internal helper to save a single setting.
  Future<void> _saveSetting(String key, String value) async {
    await _db.setSetting(key, value);
  }
}

/// Provider for the settings controller.
final settingsControllerProvider =
    NotifierProvider<SettingsController, UserSettings>(SettingsController.new);

/// Extension to map [UserSettings] punctuation multiplier values onto a
/// [PauseConfig] used by the timing engine.
///
/// The settings model keeps question mark and exclamation multipliers
/// separate, while the engine's PauseConfig combines them into a single
/// value; we use their average so either slider still has an effect.
extension UserSettingsPauseConfigMapper on UserSettings {
  /// Build a [PauseConfig] from these user settings.
  PauseConfig toPauseConfig() {
    return PauseConfig(
      commaMultiplier: commaMultiplier,
      periodMultiplier: periodMultiplier,
      questionExclamationMultiplier:
          (questionMarkMultiplier + exclamationMultiplier) / 2,
      paragraphMultiplier: paragraphMultiplier,
      semicolonMultiplier: semicolonMultiplier,
      colonMultiplier: colonMultiplier,
    );
  }
}
