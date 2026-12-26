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

### Test Requirements

**All tests must pass before claiming completion:**

1. **Unit and widget tests:**
   ```bash
   flutter test
   ```
   Expected: All tests pass (currently 224+ tests)

2. **Integration tests on emulator:**
   ```bash
   flutter test integration_test/emulator_full_ui_test.dart -d emulator-5554
   ```
   Expected: All tests pass (currently 6+ tests)

3. **Do not claim success if any test fails.**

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

**DO:**
- Test with real user data when possible
- Run integration tests on emulator
- Create comprehensive test coverage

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
