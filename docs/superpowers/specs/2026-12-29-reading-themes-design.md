# Reading Themes Design

## Intent and Why

Add popular open-source reading themes (Solarized, Catppuccin, Nord, Gruvbox, Dracula, Tokyo Night, Rosé Pine) to MonoWord alongside the existing System/Light/Dark modes. Users want comfortable, proven color palettes optimized for long-form prose reading. Remove background/text color settings since themes now provide complete color schemes.

## Goals

- Add 10 new theme variants (7 families × light/dark where applicable)
- Use official MIT-licensed color palettes from each theme's documentation
- Map colors to existing Material 3 ColorScheme token structure
- Prioritize reading comfort: WCAG AA contrast (4.5:1 minimum), reduced blue light, low halation
- Add all themes to settings UI dropdown and persist selection
- Remove background color and text color pickers from settings
- Ensure all UI tests validate the new theme system

## Non-Goals

- Custom user-defined colors (themes are fixed palettes)
- Theme preview/thumbnails in settings UI (dropdown labels only)
- Per-screen theme overrides (single app-wide theme)
- Automatic theme switching based on time of day (beyond System mode)

## Constraints

- Must use existing Material 3 ColorScheme structure (no custom theme tokens)
- Themes must work with existing reader UI (ORP display, playback controls)
- Settings persistence via existing `_saveSetting`/`getSetting` database methods
- All themes must pass `flutter analyze` with zero issues
- Integration tests must verify theme switching works on emulator

## Approaches Considered

### Approach 1: Extend Existing ThemeMode Enum (REJECTED)
Add new values to the existing `themeMode` string field ('Solarized Light', 'Catppuccin Mocha', etc.).

**Trade-offs:**
- ✅ Simple, no schema changes
- ❌ Conflates theme mode (light/dark/system) with theme family (solarized/nord/etc.)
- ❌ Hard to add new theme families without bloating the enum
- ❌ Doesn't cleanly separate "which palette" from "light or dark"

### Approach 2: Separate Theme Family + Mode Fields (CHOSEN)
Add two fields: `themeFamily` ('Default', 'Solarized', 'Catppuccin', etc.) and keep `themeMode` ('System', 'Light', 'Dark'). Each family provides its own light/dark variants where applicable.

**Trade-offs:**
- ✅ Clean separation: family = which palette, mode = light/dark/system
- ✅ Easy to add new families without changing existing code
- ✅ Each theme family can have 1-2 variants (e.g., Nord is dark-only)
- ❌ Slightly more complex UI (two dropdowns instead of one)
- ❌ Requires migration logic for existing users

**Decision:** Use Approach 2. It's cleaner, more maintainable, and matches how other apps (VS Code, JetBrains) handle theme families.

### Approach 3: Theme Registry with Plugin Architecture (REJECTED)
Create a `ThemeRegistry` that allows plugins to register new themes dynamically.

**Trade-offs:**
- ✅ Extremely flexible, future-proof
- ❌ Overkill for 7 fixed theme families
- ❌ Adds complexity without benefit for this use case
- ❌ Harder to test and validate

## Design

### Theme Token Mapping

Each theme family provides a `ColorScheme` for light and/or dark variants. Map official palette colors to Material 3 tokens:

| Token | Purpose | Source from Official Palette |
|-------|---------|------------------------------|
| `surface` | Background (main reading surface) | Base/background color |
| `onSurface` | Primary text | Text/foreground color |
| `primary` | Accent (links, highlights) | Accent/highlight color |
| `onPrimary` | Text on accent | Contrast color for accent |
| `surfaceContainerHighest` | Cards, elevated surfaces | Slightly lighter/darker base |
| `outline` | Borders, dividers | Muted/border color |
| `secondary` | Secondary accent | Secondary accent from palette |

### Theme Families

1. **Solarized** (Light & Dark)
   - Light: base3 (#fdf6e3), text (#657b83), accent (#268bd2)
   - Dark: base03 (#002b36), text (#839496), accent (#268bd2)
   - Source: https://ethanschoonover.com/solarized/

2. **Catppuccin** (Latte = Light, Mocha = Dark)
   - Latte: base (#eff1f5), text (#4c4f69), accent (#1e66f5)
   - Mocha: base (#1e1e2e), text (#cdd6f4), accent (#89b4fa)
   - Source: https://catppuccin.com/

3. **Nord** (Dark only)
   - Dark: nord0 (#2e3440), text (#d8dee9), accent (#88c0d0)
   - Source: https://www.nordtheme.com/

4. **Gruvbox** (Light & Dark)
   - Light: bg (#fbf1c7), fg (#3c3836), accent (#427b58)
   - Dark: bg0 (#282828), fg (#ebdbb2), accent (#83a598)
   - Source: https://github.com/morhetz/gruvbox

5. **Dracula** (Dark only)
   - Dark: background (#282a36), text (#f8f8f2), accent (#bd93f9)
   - Source: https://draculatheme.com/

6. **Tokyo Night** (Dark only)
   - Dark: bg (#1a1b26), text (#c0caf5), accent (#7aa2f7)
   - Source: https://github.com/folke/tokyonight.nvim

7. **Rosé Pine** (Dawn = Light, Main = Dark)
   - Dawn: base (#faf4ed), text (#575279), accent (#d7827e)
   - Main: base (#191724), text (#e0def4), accent (#ebbcba)
   - Source: https://rosepinetheme.com/

### Settings UI Changes

**Remove:**
- Background color picker ListTile
- Text color picker ListTile
- `_showColorPickerDialog` method
- `_ColorPreview` widget

**Add:**
- Theme Family dropdown: 'Default', 'Solarized', 'Catppuccin', 'Nord', 'Gruvbox', 'Dracula', 'Tokyo Night', 'Rosé Pine'
- Keep existing Theme Mode dropdown: 'System', 'Light', 'Dark'

**Layout:**
```
Appearance
├── Theme Family [Dropdown]
├── Theme Mode [Dropdown] (System/Light/Dark)
├── Font Size [Slider]
└── Font Family [Dropdown]
```

### Persistence

- Store `themeFamily` as string in database (e.g., 'Solarized', 'Catppuccin')
- Keep existing `themeMode` field for light/dark/system preference
- Remove `backgroundColor` and `textColor` from settings (no longer used)
- Migration: existing users keep their current theme (Default family)

### Theme Application

In `main.dart`, watch both `settings.themeFamily` and `settings.themeMode`:

```dart
ThemeData getThemeData(String family, String mode) {
  switch (family) {
    case 'Solarized':
      return mode == 'Dark' ? AppTheme.solarizedDark() : AppTheme.solarizedLight();
    case 'Catppuccin':
      return mode == 'Dark' ? AppTheme.catppuccinMocha() : AppTheme.catppuccinLatte();
    // ... etc
    default:
      return mode == 'Dark' ? AppTheme.dark() : AppTheme.light();
  }
}
```

For themes with only one variant (Nord, Dracula, Tokyo Night), ignore the mode setting and always use that variant.

### Testing Strategy

**Unit Tests:**
- Verify each theme's ColorScheme has correct brightness
- Verify contrast ratios meet WCAG AA (4.5:1 for normal text)
- Verify all required tokens are non-null

**Integration Tests:**
- Navigate to settings, verify Theme Family dropdown exists
- Select each theme family, verify app rebuilds with new colors
- Verify theme selection persists after app restart
- Verify background/text color pickers are removed

**Emulator Verification:**
- Manually test each theme on emulator-5554
- Verify reader UI (ORP display, playback controls) works with all themes
- Verify library screen displays correctly with all themes

## Implementation Plan

1. Create theme color definitions in `lib/app/theme/reading_themes.dart`
2. Add `themeFamily` field to `UserSettings` and `SettingsController`
3. Update `AppTheme` to provide methods for each theme variant
4. Update `main.dart` to apply selected theme family
5. Remove background/text color pickers from settings UI
6. Add Theme Family dropdown to settings UI
7. Update all affected tests
8. Run full test suite on emulator
9. Verify zero analyzer issues

## Open Questions

None - all requirements are clear from the objective.

## Success Criteria

- ✅ All 10 theme variants available in settings dropdown
- ✅ Themes use official MIT-licensed palettes
- ✅ Background/text color pickers removed from settings
- ✅ Theme selection persists across app restarts
- ✅ All UI tests pass on emulator
- ✅ Zero analyzer issues
- ✅ Reader UI works correctly with all themes