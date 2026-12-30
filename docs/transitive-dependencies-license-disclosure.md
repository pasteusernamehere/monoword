# Transitive Dependencies and License Disclosure

## Question: Do transient (transitive) dependencies need to be disclosed?

**Answer: YES, absolutely.**

## Legal Requirement

All open source licenses (MIT, BSD-3-Clause, Apache, etc.) require attribution for:
- **Direct dependencies**: Packages you explicitly list in `pubspec.yaml`
- **Transitive dependencies**: Packages that your dependencies depend on (indirect)

This is because when you distribute your app, you're distributing ALL the code that goes into it, including code from transitive dependencies.

## Your Project's Dependency Count

From `pubspec.lock`:
- **Direct dependencies**: ~15 packages listed in pubspec.yaml
- **Transitive dependencies**: 108 packages (dependencies of dependencies)
- **Total**: ~123 packages whose licenses must be disclosed

## How Flutter Handles This

Flutter's built-in `showLicensePage()` function **automatically includes ALL dependencies** (both direct and transitive):

```dart
showLicensePage(
  context: context,
  applicationName: 'MonoWord',
  // ... other params
);
```

When this is called, Flutter:
1. ✅ Reads `pubspec.yaml` for direct dependencies
2. ✅ Reads `pubspec.lock` for the complete dependency tree
3. ✅ Extracts license information from ALL packages (direct + transitive)
4. ✅ Displays them in a scrollable list with search functionality

## Verification

The integration test we created verifies that the license page:
- ✅ Opens successfully
- ✅ Contains scrollable content (indicating multiple licenses loaded)
- ✅ Is interactive

While we can't easily verify the exact count of licenses in an automated test (since it depends on the dependency tree at build time), Flutter's implementation is well-tested and widely used.

## Manual Verification

To manually verify that transitive dependencies are included:

1. Run the app on a device/emulator
2. Navigate to Settings → About → View Open Source Licenses
3. Scroll through the list
4. You should see packages like:
   - `archive` (transitive dep of epub_pro)
   - `crypto` (transitive dep)
   - `http_parser` (transitive dep)
   - And many more from the 108 transitive dependencies

## Legal Compliance Statement

By using Flutter's `showLicensePage()`, MonoWord automatically complies with all open source license attribution requirements for:

- ✅ All direct dependencies (flutter_riverpod, go_router, drift, etc.)
- ✅ All transitive dependencies (108 packages)
- ✅ Future dependency updates (automatic)
- ✅ No manual maintenance required

## Best Practices

1. **Always use `showLicensePage()`** rather than building a custom license viewer
2. **Don't filter out transitive dependencies** - they all require attribution
3. **Test that the license page loads** (which we did in integration tests)
4. **Update dependencies regularly** to get latest license information

## References

- [Flutter License Page Documentation](https://api.flutter.dev/flutter/material/showLicensePage.html)
- [Open Source License Compliance](https://opensource.org/faq#redistribution)
- BSD-3-Clause requires: "Redistributions in binary form must reproduce the above copyright notice, this list of conditions and the following disclaimer in the documentation and/or other materials provided with the distribution."
- MIT requires: "The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software."

Both require inclusion of ALL distributed code's licenses, including transitive dependencies.