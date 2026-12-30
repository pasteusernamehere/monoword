# Plan: Open Source Disclosure Widget for Settings Screen

## Overview
Add an "About" section to the settings screen that navigates to a dedicated About screen showing app information and open source licenses using Flutter's built-in `showLicensePage()` mechanism, with proper legal compliance for all third-party dependencies.

## Legal Compliance Requirements Analysis

### Your Third-Party Dependencies and Their Licenses:

**Direct Dependencies:**
1. **flutter_riverpod** (^3.5.0) - MIT License
   - Copyright holder: Reno Dart
   - Requirement: Include copyright notice and license text
   
2. **go_router** (^18.2.1) - BSD-3-Clause License
   - Copyright holder: The Flutter Authors
   - Requirements: 
     - Retain copyright notice, conditions list, and disclaimer in source code
     - Reproduce same in documentation/materials for binary distributions
     
3. **drift** (^2.36.0) - MIT License
   - Copyright holder: Simon Binder
   - Requirement: Include copyright notice and license text
   
4. **sqlite3_flutter_libs** (^0.6.0+eol) - MIT License
   - Copyright holder: Simon Binder (2020)
   - Requirement: Include copyright notice and license text
   
5. **epub_pro** (^5.6.0) - Dual licensed: BSD-3-Clause AND MIT
   - Copyright holders: Colin Nelson (2017), Walter Tay Ann Lee (2025)
   - Requirements: Follow either BSD-3-Clause or MIT requirements
   
6. **file_picker** (^13.6.3) - MIT License
   - Requirement: Include copyright notice and license text
   
7. **equatable** (^3.0.0) - MIT License (inferred from common usage)
8. **freezed_annotation** (^3.1.0) - MIT License (inferred)
9. **path** (^1.9.0) - BSD-3-Clause License
   - Copyright holder: The Dart project authors
   
10. **material_ui** (any) - BSD-3-Clause License
    - Copyright holder: The Flutter Authors (2013)
    - Requirements: Same as go_router above
    
11. **icu_kit** (^0.2.0) - Unicode-3.0 AND MIT dual license
    - Based on ICU4X by Unicode, Inc.
    - Requirements: Include appropriate attribution

### BSD-3-Clause Legal Obligations (for go_router, path, material_ui):
When distributing binaries or source code, you MUST:
1. Retain the original copyright notice
2. Include the complete list of conditions  
3. Include the warranty disclaimer
4. For binary distributions: reproduce these in documentation/materials provided with distribution

### MIT License Obligations (for flutter_riverpod, drift, sqlite3_flutter_libs, epub_pro, file_picker):
Simpler requirements:
1. Include the copyright notice and permission notice
2. Can be included in any form (source, binary, documentation)

## Current State Analysis
- **Settings Screen**: Located at `lib/features/settings/presentation/settings_screen.dart`
- **Architecture**: Uses Riverpod for state management, GoRouter for navigation
- **Current Sections**: Reading Speed, Appearance, ORP Settings, Advanced, Reset
- **No existing About/License functionality**

## Implementation Plan

### Phase 1: Create About Screen Component
**File**: `lib/features/settings/presentation/about_screen.dart` (new file)

Create a new stateless widget that displays:
- App icon/logo placeholder
- App name: "MonoWord"
- Version from pubspec.yaml (1.0.0+1)
- Description: "A polished, offline-first RSVP speed reading application with EPUB support."
- Copyright notice: "© 2026 Scott Morton"
- License button that triggers `showLicensePage()`

**Key Design Decisions:**
- Use Material UI components consistent with rest of app
- Include proper theming support (dark/light mode)
- Add back navigation in AppBar
- Make it scrollable for smaller screens

### Phase 2: Add Route to Router
**File**: `lib/app/router.dart`

Add new route:
```dart
GoRoute(
  path: '/about',
  name: RouteNames.about,
  builder: (context, state) => const AboutScreen(),
),
```

Update `RouteNames` class to include:
```dart
static const String about = 'about';
```

### Phase 3: Add About Section to Settings Screen
**File**: `lib/features/settings/presentation/settings_screen.dart`

Add new section after Reset section:
```dart
_buildSection(context, 'About', [
  ListTile(
    leading: const Icon(Icons.info_outline),
    title: const Text('About MonoWord'),
    subtitle: const Text('App information and open source licenses'),
    onTap: () => context.pushNamed(RouteNames.about),
  ),
]),
```

### Phase 4: Implement License Display Logic
**File**: `lib/features/settings/presentation/about_screen.dart`

Implement license viewing using Flutter's built-in mechanism:
```dart
ElevatedButton(
  onPressed: () {
    showLicensePage(
      context: context,
      applicationName: 'MonoWord',
      applicationVersion: '1.0.0',
      applicationLegalese: '© 2026 Scott Morton\n\nThis software uses third-party open source components.\nSee licenses below for details.',
      applicationIcon: Image.asset('assets/icon/icon.png'), // if available
    );
  },
  child: const Text('View Open Source Licenses'),
)
```

**Important Note**: Flutter's `showLicensePage()` automatically extracts license information from ALL dependencies listed in pubspec.yaml and their transitive dependencies. This ensures legal compliance without manual maintenance.

### Phase 5: Testing Strategy
**Files to create/update:**
- `test/widget/about_screen_test.dart` (new)
- Update existing settings tests if needed

**Test Coverage:**
1. **Unit Tests**: Verify AboutScreen renders correctly with all elements
2. **Widget Tests**: Test navigation from settings to about screen
3. **Integration Tests**: Verify license page displays properly and contains required attributions

**Test Examples:**
```dart
testWidgets('AboutScreen shows app info', (tester) async {
  await tester.pumpWidget(const MaterialApp(home: AboutScreen()));
  
  expect(find.text('MonoWord'), findsOneWidget);
  expect(find.text('1.0.0'), findsOneWidget);
  expect(find.textContaining('RSVP speed reading'), findsOneWidget);
});

testWidgets('License button opens license page', (tester) async {
  await tester.pumpWidget(const MaterialApp(home: AboutScreen()));
  
  await tester.tap(find.text('View Open Source Licenses'));
  await tester.pumpAndSettle();
  
  expect(find.text('Licenses'), findsOneWidget);
});

testWidgets('License page contains BSD-3-Clause attribution', (tester) async {
  // Test that go_router, material_ui, path licenses are shown
  await tester.pumpWidget(const MaterialApp(home: AboutScreen()));
  
  await tester.tap(find.text('View Open Source Licenses'));
  await tester.pumpAndSettle();
  
  // Scroll through and verify BSD-3-Clause content appears
  expect(find.textContaining('BSD'), findsWidgets);
});
```

### Phase 6: Verification Steps
Following AGENTS.md requirements:

1. **Run analyzer**: `flutter analyze` - must show "No issues found!"
2. **Run all tests**: `flutter test` - all tests must pass
3. **Manual testing on emulator**: 
   - Navigate to Settings → About
   - Verify app information displays correctly
   - Tap license button and verify license page opens
   - Scroll through licenses to verify BSD-3-Clause and MIT notices appear
   - Test navigation back from about screen
4. **Check for debug prints**: Ensure no `print()` statements added

## File Changes Summary

### New Files:
- `lib/features/settings/presentation/about_screen.dart`
- `test/widget/about_screen_test.dart`

### Modified Files:
- `lib/app/router.dart` (add about route)
- `lib/features/settings/presentation/settings_screen.dart` (add About section)

## Dependencies Used
No new dependencies required - using Flutter's built-in `showLicensePage()` which automatically handles all package licenses.

## Success Criteria
✅ About section appears in settings screen below Reset  
✅ Tapping "About MonoWord" navigates to dedicated about screen  
✅ About screen displays app name, version, description, and copyright  
✅ License button opens standard Flutter license page showing all dependencies  
✅ All BSD-3-Clause attributions are visible (go_router, material_ui, path)  
✅ All MIT attributions are visible (flutter_riverpod, drift, etc.)  
✅ All analyzer checks pass with zero issues  
✅ All tests pass (existing + new)  
✅ Manual testing confirms functionality on emulator  

## Legal Compliance Checklist for Future Updates

### When Adding New Dependencies:
- [ ] Check license type on pub.dev package page
- [ ] If BSD-3-Clause: Ensure attribution will appear in license page
- [ ] If MIT: Verify copyright notice is included
- [ ] If GPL/Copyleft: **STOP** - may require source code disclosure of entire app
- [ ] Run `flutter pub deps` to see full dependency tree
- [ ] Test that new licenses appear in showLicensePage()

### When Updating Existing Dependencies:
- [ ] Check if license changed between versions
- [ ] Verify copyright holder information is still accurate
- [ ] Re-run license page tests after updates

### Quarterly Review:
- [ ] Run `flutter pub outdated` to check for dependency updates
- [ ] Review any newly added transitive dependencies
- [ ] Verify no copyleft licenses were introduced
- [ ] Update this checklist if new license types are encountered

## Estimated Effort
- **Implementation**: 2-3 hours
- **Testing**: 1-2 hours  
- **Verification & Polish**: 1 hour
- **Total**: ~4-6 hours

## Risk Assessment
**Low Risk**: 
- Using Flutter's built-in license mechanism reduces complexity
- No database changes required
- Minimal impact to existing code
- Well-tested pattern used throughout Flutter ecosystem
- Automatic extraction ensures no missed dependencies

## Future Enhancements (Out of Scope)
- Custom styling for license page
- Additional credits/contributors section
- Links to project repositories
- Changelog viewer
- Automated license compliance checking in CI/CD
