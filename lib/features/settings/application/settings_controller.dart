import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Represents all user-configurable settings.
class UserSettings {
  const UserSettings({
    this.defaultWpm = 300,
    this.minWpm = 100,
    this.maxWpm = 1000,
    this.fontSize = 24.0,
    this.fontFamily = 'System',
    this.orpHighlightingEnabled = true,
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
    this.backgroundColor = '#FFFFFF',
    this.textColor = '#000000',
    this.themeMode = 'System',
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
  }) {
    return UserSettings(
      defaultWpm: defaultWpm ?? this.defaultWpm,
      minWpm: minWpm ?? this.minWpm,
      maxWpm: maxWpm ?? this.maxWpm,
      fontSize: fontSize ?? this.fontSize,
      fontFamily: fontFamily ?? this.fontFamily,
      orpHighlightingEnabled: orpHighlightingEnabled ?? this.orpHighlightingEnabled,
      commaMultiplier: commaMultiplier ?? this.commaMultiplier,
      periodMultiplier: periodMultiplier ?? this.periodMultiplier,
      questionMarkMultiplier: questionMarkMultiplier ?? this.questionMarkMultiplier,
      exclamationMultiplier: exclamationMultiplier ?? this.exclamationMultiplier,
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
    );
  }
}

/// Controller for managing user settings.
class SettingsController extends StateNotifier<UserSettings> {
  SettingsController() : super(const UserSettings());

  /// Update the default WPM.
  void setDefaultWpm(int wpm) {
    state = state.copyWith(defaultWpm: wpm);
    _saveSettings();
  }

  /// Update min/max WPM bounds.
  void setWpmBounds({int? min, int? max}) {
    if (min != null && max != null && min <= max) {
      state = state.copyWith(minWpm: min, maxWpm: max);
      _saveSettings();
    }
  }

  /// Update font size.
  void setFontSize(double size) {
    state = state.copyWith(fontSize: size);
    _saveSettings();
  }

  /// Update font family.
  void setFontFamily(String family) {
    state = state.copyWith(fontFamily: family);
    _saveSettings();
  }

  /// Toggle ORP highlighting.
  void setOrpHighlighting(bool enabled) {
    state = state.copyWith(orpHighlightingEnabled: enabled);
    _saveSettings();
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
    _saveSettings();
  }

  /// Toggle automatic resume.
  void setAutoResume(bool enabled) {
    state = state.copyWith(autoResumeEnabled: enabled);
    _saveSettings();
  }

  /// Update screen orientation preference.
  void setScreenOrientation(String orientation) {
    state = state.copyWith(screenOrientation: orientation);
    _saveSettings();
  }

  /// Toggle keep screen awake.
  void setKeepScreenAwake(bool enabled) {
    state = state.copyWith(keepScreenAwake: enabled);
    _saveSettings();
  }

  /// Toggle reader controls visibility.
  void setShowReaderControls(bool show) {
    state = state.copyWith(showReaderControls: show);
    _saveSettings();
  }

  /// Update background color.
  void setBackgroundColor(String color) {
    state = state.copyWith(backgroundColor: color);
    _saveSettings();
  }

  /// Update text color.
  void setTextColor(String color) {
    state = state.copyWith(textColor: color);
    _saveSettings();
  }

  /// Update theme mode.
  void setThemeMode(String mode) {
    state = state.copyWith(themeMode: mode);
    _saveSettings();
  }

  /// Save settings to database (placeholder for now).
  Future<void> _saveSettings() async {
    // TODO: Implement database persistence in future task
    // For now, settings are kept in memory only
  }
}

/// Provider for the settings controller.
final settingsControllerProvider =
    StateNotifierProvider<SettingsController, UserSettings>((ref) {
  return SettingsController();
});
