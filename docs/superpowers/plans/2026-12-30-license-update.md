# License Update Implementation Plan

**Goal:** Add GitHub repository link to LICENSE file and update about screen to accurately reflect MIT licensing without copyright claim.

**Architecture:** Update the LICENSE text file to include a repository URL, then modify the about screen to remove "All rights reserved" language and add a section showing MonoWord's own MIT license with a link to the full license on GitHub.

**Tech Stack:** Flutter/Dart, material_ui package

**Spec:** User request to update license with GitHub link and fix about box to reflect independent developer status and MIT licensing.

## Global Constraints

- Must use material_ui package (not flutter/material.dart)
- Maintain existing code style and patterns from about_screen.dart
- All changes must pass `flutter analyze` with zero issues
- Update both the LICENSE file and the about screen UI
- Remove "All rights reserved" language since MIT license doesn't reserve all rights
- Add link to https://github.com/pasteusernamehere/monoword in LICENSE file

## Review Focus

- License text accuracy: Does the updated LICENSE properly reference the repository without changing the MIT license terms?
- About screen clarity: Will users understand MonoWord is MIT licensed and where to find the full license?
- Copyright language: Is "All rights reserved" removed and replaced with accurate attribution?
- Link functionality: Can users click/navigate to the GitHub repository from both the LICENSE file reference and about screen?

---

### Task 1: Update LICENSE File

**Files:**
- Modify: `LICENSE`

**Interfaces:**
- Consumes: Nothing (standalone file update)
- Produces: Updated LICENSE file with repository URL reference

- [ ] **Step 1: Add repository URL after copyright line**

Add a new line after "Copyright (c) 2026 Scott Morton" with the GitHub repository URL. The line should be:
```
Project Repository: https://github.com/pasteusernamehere/monoword
```

- [ ] **Step 2: Verify LICENSE file content**

Run: `cat LICENSE`
Expected: File shows MIT license text with copyright line followed by repository URL, then the rest of the standard MIT license terms.

- [ ] **Step 3: Commit LICENSE update**

```bash
git add LICENSE
git commit -m "Add GitHub repository link to LICENSE file"
```

---

### Task 2: Update About Screen Copyright Section

**Files:**
- Modify: `lib/features/settings/presentation/about_screen.dart`

**Interfaces:**
- Consumes: Nothing (standalone UI update)
- Produces: Updated copyright section that removes "All rights reserved" and clarifies MIT licensing

- [ ] **Step 1: Update copyright card text**

In the Copyright card (lines 86-106), change the Text widget from:
```dart
Text(
  '© 2026 Scott Morton\nAll rights reserved.',
  style: Theme.of(context).textTheme.bodyMedium,
),
```

To:
```dart
Text(
  '© 2026 Scott Morton\nIndependent Developer',
  style: Theme.of(context).textTheme.bodyMedium,
),
```

- [ ] **Step 2: Run analyzer to verify no issues**

Run: `flutter analyze`
Expected: "No issues found!" or only pre-existing issues unrelated to this change.

- [ ] **Step 3: Commit copyright update**

```bash
git add lib/features/settings/presentation/about_screen.dart
git commit -m "Update copyright section to remove 'All rights reserved' and clarify independent developer status"
```

---

### Task 3: Add License Information Card to About Screen

**Files:**
- Modify: `lib/features/settings/presentation/about_screen.dart`

**Interfaces:**
- Consumes: Nothing (standalone UI addition)
- Produces: New card showing MonoWord's MIT license with link to GitHub

- [ ] **Step 1: Add new License card before the Open Source Licenses card**

Insert a new Card widget after the Copyright card (after line 107) and before the "Open Source Licenses" card. The new card should display:
- Title: "License"
- Body text stating MonoWord is licensed under MIT License
- A link button to view the full license on GitHub

```dart
const SizedBox(height: 16),

// License information card
Card(
  child: Padding(
    padding: const EdgeInsets.all(16.0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'License',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),
        Text(
          'MonoWord is licensed under the MIT License.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () async {
            final Uri url = Uri.parse('https://github.com/pasteusernamehere/monoword/blob/main/LICENSE');
            if (await canLaunchUrl(url)) {
              await launchUrl(url, mode: LaunchMode.externalApplication);
            }
          },
          icon: const Icon(Icons.gavel_outlined),
          label: const Text('View MIT License'),
        ),
      ],
    ),
  ),
),
```

- [ ] **Step 2: Add url_launcher import if not present**

Check the imports at the top of about_screen.dart. If `package:url_launcher/url_launcher.dart` is not imported, add it:

```dart
import 'package:url_launcher/url_launcher.dart';
```

Note: Check pubspec.yaml first to ensure url_launcher is already a dependency. If not, you'll need to run `flutter pub add url_launcher`.

- [ ] **Step 3: Run analyzer to verify no issues**

Run: `flutter analyze`
Expected: "No issues found!" or only pre-existing issues unrelated to this change.

- [ ] **Step 4: Commit license card addition**

```bash
git add lib/features/settings/presentation/about_screen.dart pubspec.yaml pubspec.lock
git commit -m "Add MIT License information card with GitHub link to about screen"
```

---

### Task 4: Update Tests for About Screen Changes

**Files:**
- Modify: `test/widget/about_screen_test.dart`
- Modify: `integration_test/about_screen_ui_test.dart`

**Interfaces:**
- Consumes: Updated about_screen.dart from Task 3
- Produces: Updated tests that verify new license card and copyright text

- [ ] **Step 1: Update widget test to check for "Independent Developer" text**

In `test/widget/about_screen_test.dart`, find the test that checks copyright information and update it to expect "Independent Developer" instead of "All rights reserved". Add assertions for the new License card.

Add a test or update existing test to verify:
- Copyright section shows "© 2026 Scott Morton" and "Independent Developer"
- License card exists with title "License"
- License card contains text about MIT License
- License card has a button labeled "View MIT License"

- [ ] **Step 2: Run widget tests**

Run: `flutter test test/widget/about_screen_test.dart`
Expected: All tests pass.

- [ ] **Step 3: Update integration test if needed**

Check `integration_test/about_screen_ui_test.dart` for any assertions about copyright text or license information. Update them to match the new content.

- [ ] **Step 4: Run integration tests on emulator**

Run: `flutter test integration_test/about_screen_ui_test.dart -d emulator-5554`
Expected: All tests pass, verifying the new UI elements appear correctly.

- [ ] **Step 5: Commit test updates**

```bash
git add test/widget/about_screen_test.dart integration_test/about_screen_ui_test.dart
git commit -m "Update about screen tests for license information and copyright changes"
```

---

### Task 5: Final Verification

**Files:**
- All modified files from Tasks 1-4

**Interfaces:**
- Consumes: All previous tasks
- Produces: Verified, complete implementation ready for review

- [ ] **Step 1: Run full analyzer**

Run: `flutter analyze`
Expected: "No issues found!"

- [ ] **Step 2: Run all tests**

Run: `flutter test`
Expected: All tests pass (currently 240+ tests).

- [ ] **Step 3: Verify LICENSE file content**

Run: `cat LICENSE | head -5`
Expected: Shows MIT License header, copyright line, and repository URL.

- [ ] **Step 4: Manual verification on emulator**

Run the app on emulator and navigate to Settings → About:
- Verify Copyright section shows "© 2026 Scott Morton" and "Independent Developer"
- Verify new License card appears with MIT License information
- Verify "View MIT License" button opens GitHub in browser
- Verify existing "View Open Source Licenses" button still works

- [ ] **Step 5: Review git log**

Run: `git log --oneline -5`
Expected: Shows the commits from Tasks 1-4 with clear, descriptive messages.
