# AGENTS.md - Development Guidelines for RSVP Reader

This document outlines the standards and expectations for AI agents working on the RSVP Reader project.

## Project Overview

RSVP Reader is a Flutter-based speed reading application for EPUB books using Rapid Serial Visual Presentation (RSVP) technology. The app targets Android and iOS platforms with a focus on offline-first functionality and privacy.

## Code Quality Standards

### Analyzer Requirements

**CRITICAL: When goals are achieved, there should be ZERO problems in VSCode.**

Before claiming any task is complete:

1. **Run the analyzer:**
   ```bash
   flutter analyze
   ```

2. **Expected output:**
   ```
   Analyzing MonoFocus...
   No issues found! (ran in X.Xs)
   ```

3. **If issues are found:**
   - Fix all errors, warnings, and info-level issues
   - Do not claim success until `flutter analyze` reports "No issues found!"
   - Common issues to watch for:
     - Unused imports
     - Unused variables
     - Deprecated member usage
     - Type mismatches
     - Null safety violations
     - **Debug print statements** (see below)

### No Debug Print Statements in Tests

**CRITICAL: Do not add `print()` statements to test files for debugging purposes.**

When writing or modifying tests:

1. **Never add debug prints**: Do not add `print()` statements to track test execution, variable values, or widget states. These create analyzer warnings (`avoid_print`) that must be fixed before claiming completion.

2. **Use proper assertions instead**: If you need to verify intermediate state, use `expect()` assertions rather than printing values.

3. **If debugging is necessary**: Use the debugger or add temporary prints only during active development, but **remove them before committing**. The final committed code must have zero `avoid_print` warnings.

4. **Check before committing**: Run `flutter analyze` and ensure no new `avoid_print` warnings were introduced by your changes.

**Example of what NOT to do:**
```dart
testWidgets('My test', (tester) async {
  print('Starting test');  // ❌ Don't do this
  await tester.pumpWidget(MyApp());
  print('Widget pumped');  // ❌ Don't do this
  
  final value = getValue();
  print('Value is: $value');  // ❌ Don't do this
  
  expect(value, equals(42));
});
```

**Example of what TO do:**
```dart
testWidgets('My test', (tester) async {
  await tester.pumpWidget(MyApp());
  
  final value = getValue();
  expect(value, equals(42));  // ✅ Use assertions instead
});
```

### Debug Logging in Production Code

**Prefer `developer.log` over `print()` for debugging in production code (lib/ directory).**

The `dart:developer` library provides structured logging that integrates with Flutter's debugging tools and can be filtered by log level.

**When to use `developer.log`:**
- Debugging issues in production code (not tests)
- Logging important state changes or errors
- Temporary debugging during development (remove before committing if not needed long-term)

**Example:**
```dart
import 'dart:developer' as developer;

void someFunction() {
  // ✅ Use developer.log for structured logging
  developer.log('Processing EPUB file', name: 'EpubParser');
  
  try {
    final result = parseEpub();
    developer.log('Successfully parsed: $result', name: 'EpubParser');
  } catch (e) {
    developer.log('Parse error: $e', name: 'EpubParser', error: e);
  }
}
```

**Why prefer `developer.log` over `print()`:**
- Structured logging with names/tags for filtering
- Integrates with Flutter DevTools logging panel
- Can include error objects and stack traces
- Respects log levels (info, warning, error)
- Doesn't trigger `avoid_print` analyzer warnings

**Alternative: `debugPrint`**

For simple debugging output in production code, `debugPrint` from `package:flutter/foundation.dart` is also acceptable:

```dart
import 'package:flutter/foundation.dart';

void someFunction() {
  // ✅ debugPrint is throttled and doesn't trigger analyzer warnings
  debugPrint('Processing EPUB file');
  
  try {
    final result = parseEpub();
    debugPrint('Successfully parsed: $result');
  } catch (e) {
    debugPrint('Parse error: $e');
  }
}
```

**When to use `debugPrint`:**
- Quick debugging output during development
- When you don't need structured logging features
- Simple state tracking or progress updates
- It's throttled to prevent console flooding

**Note:** In test files, continue to avoid both `print()` and `developer.log`. Use assertions (`expect()`) to verify behavior instead.

### Test Requirements

**CRITICAL: Tests must prove all functionality within reason. By default, every feature or bug fix must be accompanied by tests that actually verify the behavior works — not placeholder assertions like `expect(true, isTrue)`.**

**All tests must pass before claiming completion:**

1. **Unit and widget tests:**
   ```bash
   flutter test
   ```
   Expected: All tests pass (currently 240+ tests)

2. **Integration tests on emulator:**
   ```bash
   flutter test integration_test/emulator_full_ui_test.dart -d emulator-5554
   ```
   Expected: All tests pass (currently 6+ tests)

3. **Do not claim success if any test fails.**

### Testing Philosophy

**Tests must prove functionality, not just exist:**

- **Real assertions**: Tests must verify actual behavior (e.g., "word index is 50 after skipForward", not `expect(true, isTrue)`)
- **Navigation tests**: When testing back buttons or navigation, assert that the destination page is shown (e.g., `expect(find.text('Settings'), findsNothing)` after tapping back)
- **State verification**: When testing state changes, verify the actual state values (e.g., `expect(state.currentWordIndex, equals(50))`)
- **Database verification**: When testing persistence, query the database and verify the saved values match expectations
- **Device verification**: For critical features (resume, navigation), run integration tests on the actual device/emulator to prove it works in production

**Example of good vs bad tests:**

❌ **Bad (placeholder):**
```dart
test('skipForward saves progress', () {
  expect(true, isTrue); // Proves nothing!
});
```

✅ **Good (real assertion):**
```dart
testWidgets('skipForward updates word index and saves to database', (WidgetTester tester) async {
  final db = AppDatabase.forTesting();
  final bookId = await db.insertBook(...);
  
  controller.skipForward(words: 50);
  
  expect(controller.state.currentWordIndex, equals(50));
  
  await controller.pauseReading();
  
  final progress = await db.getProgress(bookId);
  expect(progress!.wordIndex, equals(50));
});
```

**If you cannot write a test that proves the functionality works, the feature is not complete.**

## Development Workflow

### Before Starting Work

1. **Check current status:**
   ```bash
   flutter analyze
   flutter test
   ```

2. **Ensure clean state:**
   - No analyzer issues
   - All tests passing
   - Working tree clean (or note uncommitted changes)

### During Development

1. **Make incremental changes:**
   - Fix one issue at a time
   - Run `flutter analyze` after each significant change
   - Run relevant tests frequently

2. **Write tests for new features:**
   - Unit tests for business logic
   - Widget tests for UI components
   - Integration tests for user flows

3. **Update documentation:**
   - Update README.md if adding features
   - Update CHANGELOG.md for version changes
   - Add inline comments for complex logic

### Before Completing Work

1. **Run full verification:**
   ```bash
   flutter analyze  # Must show "No issues found!"
   flutter test     # All tests must pass
   ```

2. **Test on emulator if UI changes:**
   ```bash
   flutter test integration_test/emulator_full_ui_test.dart -d emulator-5554
   ```

3. **Commit with clear messages:**
   - Describe what was fixed/added
   - Reference issue numbers if applicable
   - Include test results in commit message

## Common Pitfalls to Avoid

### 1. Claiming Success Without Verification

**DON'T:**
- Say "fixed" without running `flutter analyze`
- Claim tests pass without running them
- Assume changes work without testing on emulator

**DO:**
- Always run the analyzer before claiming completion
- Run all relevant tests
- Verify on actual device/emulator for UI changes

### 2. Ignoring Analyzer Warnings

**DON'T:**
- Leave unused imports
- Ignore deprecated member warnings
- Suppress warnings without justification

**DO:**
- Fix all analyzer issues
- Use `// ignore:` comments only when necessary and documented
- Keep the codebase clean

### 3. Incomplete Testing

**DON'T:**
- Test only with bundled fixtures
- Skip integration tests
- Assume unit tests cover everything
- Write placeholder tests that don't prove functionality (e.g., `expect(true, isTrue)`)
- Claim a feature works without a test that verifies the actual behavior

**DO:**
- Test with real user data when possible
- Run integration tests on emulator for critical features
- Create comprehensive test coverage with real assertions
- Write tests that would fail if the feature was broken
- Verify navigation actually occurs (not just that buttons exist)
- Query databases to verify persistence works correctly

## Project-Specific Guidelines

### EPUB Handling

- Always test with multiple EPUB files of varying sizes and structures
- Handle edge cases: empty chapters, missing content, large files
- Validate text extraction quality (no duplicate titles, proper formatting)
- Skip front matter intelligently (cover, TOC, copyright pages)

### UI/UX Standards

- Use `material_ui` package consistently (not flutter/material.dart)
- Ensure proper localization support
- Test with different screen sizes and orientations
- Verify accessibility features work correctly
- **CRITICAL: All UI features must have full UI automation tests** that verify the feature works end-to-end on the actual device/emulator. This includes:
  - Navigation flows (back buttons, forward navigation)
  - User interactions (taps, swipes, gestures)
  - Visual elements rendering correctly
  - State changes persisting across screens
  - **Never claim a UI feature works without running full UI automation tests on the device**

### Database Migrations

- Always test database schema changes
- Provide migration paths for existing users
- Test with both fresh installs and upgrades

### State Management

- Use Riverpod providers consistently
- Avoid state pollution between tests
- Clean up resources in dispose methods
- Test state transitions thoroughly

## Testing Strategy

### Unit Tests
- Test business logic in isolation
- Mock external dependencies
- Aim for high coverage of core functionality

### Widget Tests
- Test UI components independently
- Verify user interactions
- Check responsive behavior

### Integration Tests
- Test complete user flows
- Run on actual emulator/device
- Use real EPUB files when possible
- Clean up state between tests (use tearDown)

## Documentation Standards

### Code Comments
- Explain why, not what
- Document complex algorithms
- Note performance considerations
- Mark technical debt with TODO comments (and address them)

### Commit Messages
- Use present tense ("fix" not "fixed")
- Be specific about what changed
- Reference related issues
- Include test results when relevant

### README Updates
- Keep feature list current
- Update installation instructions
- Document new dependencies
- Add examples for new features

## Performance Considerations

- Test with large EPUB files (20MB+)
- Monitor memory usage during reading sessions
- Ensure smooth 60fps during word transitions
- Pre-tokenize chapters before playback
- Lazy-load chapter content when possible

## Security and Privacy

- No analytics or tracking without explicit user consent
- Store all data locally
- Don't transmit book content over network
- Follow privacy-by-design principles

## Release Process

1. **Version bump:**
   - Update version in pubspec.yaml
   - Update CHANGELOG.md
   - Create git tag

2. **Build artifacts:**
   ```bash
   flutter build apk --release
   flutter build appbundle --release  # For Play Store
   ```

3. **Testing:**
   - Test release builds on real devices
   - Verify all features work in release mode
   - Check performance and memory usage

4. **Documentation:**
   - Update RELEASE_NOTES
   - Document known issues
   - Provide migration guide if needed

## Emergency Procedures

### If Tests Fail

1. Don't panic
2. Read the error messages carefully
3. Check recent changes
4. Revert if necessary
5. Fix incrementally with tests

### If Analyzer Shows Issues

1. Run `flutter analyze` to see all issues
2. Fix errors first, then warnings, then info
3. Run analyzer again after each fix
4. Don't proceed until clean

### If Emulator Tests Fail

1. Check emulator is running and accessible
2. Verify app is installed correctly
3. Check for database state pollution
4. Clean up and retry

## Questions and Support

- Check existing documentation first
- Review similar code in the project
- Ask clarifying questions before making assumptions
- Document decisions for future reference

---

**Remember: Quality over speed. It's better to take time and do it right than to rush and introduce bugs.**
