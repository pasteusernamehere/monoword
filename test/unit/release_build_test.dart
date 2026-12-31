import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:monoword/app/version.dart';

/// Guards the parts of the Android build that only matter for a release.
void main() {
  final gradle = File('android/app/build.gradle.kts').readAsStringSync();

  test('the release build is shrunk, and leaves splitting to Flutter', () {
    expect(gradle, contains('isMinifyEnabled = true'));
    expect(gradle, contains('isShrinkResources = true'));
    // A splits block breaks app bundles; --split-per-abi works without one.
    expect(gradle, isNot(contains('splits {')));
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

  test('the release build cannot use the internet', () {
    const internet = 'android.permission.INTERNET';
    String manifest(String variant) =>
        File('android/app/src/$variant/AndroidManifest.xml').readAsStringSync();

    expect(manifest('main'), isNot(contains(internet)));
    // Removing it also covers a plugin that asks for it.
    expect(
      manifest('release'),
      matches(RegExp('android:name="$internet"\\s+tools:node="remove"')),
    );
  });

  test('the app shows the version that is published', () {
    expect(
      File('pubspec.yaml').readAsStringSync(),
      matches(RegExp('^version: ${RegExp.escape(appVersion)}\\+\\d+\$',
          multiLine: true)),
    );
  });

  test('the app does not ship test files', () {
    expect(
      File('pubspec.yaml').readAsStringSync(),
      isNot(contains('test/fixtures')),
    );
  });
}
