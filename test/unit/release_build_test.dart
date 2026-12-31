import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards the parts of the Android build that only matter for a release.
void main() {
  final gradle = File('android/app/build.gradle.kts').readAsStringSync();

  test('the release build is shrunk and built per ABI', () {
    expect(gradle, contains('isMinifyEnabled = true'));
    expect(gradle, contains('isShrinkResources = true'));
    for (final abi in ['armeabi-v7a', 'arm64-v8a', 'x86_64']) {
      expect(gradle, contains(abi));
    }
  });

  test('signing secrets stay out of the repository', () {
    expect(gradle, contains('keystorePropertiesFile.exists()'));
    expect(
      File('.gitignore').readAsStringSync(),
      allOf(
        contains('android/key.properties'),
        contains('*.jks'),
        contains('*.keystore'),
      ),
    );
    expect(
      File('android/key.properties.template').readAsStringSync(),
      allOf(contains('storePassword'), contains('keyAlias')),
    );
  });

  test('the package name is the published one', () {
    expect(gradle, contains('applicationId = "com.infinitylab.monoword"'));
    expect(gradle, contains('namespace = "com.infinitylab.monoword"'));
  });

  test('the app does not ship test files', () {
    expect(
      File('pubspec.yaml').readAsStringSync(),
      isNot(contains('test/fixtures')),
    );
  });
}
