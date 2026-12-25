import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Integration tests for Android release build configuration.
/// 
/// These tests verify that the release build is properly configured
/// for production deployment to Google Play Store.
void main() {
  group('Android Release Build Configuration', () {
    test('build.gradle.kts exists and is configured', () {
      final buildFile = File('android/app/build.gradle.kts');
      
      expect(buildFile.existsSync(), isTrue);
      
      final content = buildFile.readAsStringSync();
      
      // Verify application ID is set
      expect(content, contains('applicationId = "com.rsvpreader.app"'));
      
      // Verify min SDK is configured (either explicit or via flutter.minSdkVersion)
      expect(
        content.contains('minSdk = 21') || content.contains('flutter.minSdkVersion'),
        isTrue,
        reason: 'Expected either explicit minSdk = 21 or flutter.minSdkVersion',
      );
      
      // Verify signing config is present
      expect(content, contains('signingConfigs'));
      
      // Verify minification is enabled for release
      expect(content, contains('isMinifyEnabled = true'));
    });

    test('proguard-rules.pro exists', () {
      final proguardFile = File('android/app/proguard-rules.pro');
      
      expect(proguardFile.existsSync(), isTrue);
      
      final content = proguardFile.readAsStringSync();
      
      // Verify it contains Flutter rules
      expect(content, contains('io.flutter'));
    });

    test('key.properties.template exists for reference', () {
      final templateFile = File('android/key.properties.template');
      
      expect(templateFile.existsSync(), isTrue);
      
      final content = templateFile.readAsStringSync();
      
      // Verify it contains required fields
      expect(content, contains('storeFile'));
      expect(content, contains('storePassword'));
      expect(content, contains('keyAlias'));
      expect(content, contains('keyPassword'));
    });

    test('key.properties is in .gitignore', () {
      final gitignoreFile = File('.gitignore');
      
      expect(gitignoreFile.existsSync(), isTrue);
      
      final content = gitignoreFile.readAsStringSync();
      
      // Verify key.properties is excluded
      expect(content, contains('android/key.properties'));
      
      // Verify keystore files are excluded
      expect(content, contains('*.jks'));
      expect(content, contains('*.keystore'));
    });

    test('build.gradle.kts handles missing key.properties gracefully', () {
      final buildFile = File('android/app/build.gradle.kts');
      final content = buildFile.readAsStringSync();
      
      // Should check if file exists before loading
      expect(content, contains('keystorePropertiesFile.exists()'));
      
      // Should fall back to debug signing if no key.properties
      expect(content, contains('signingConfigs.getByName("debug")'));
    });

    test('release build type is properly configured', () {
      final buildFile = File('android/app/build.gradle.kts');
      final content = buildFile.readAsStringSync();
      
      // Verify release build type section exists
      expect(content, contains('buildTypes'));
      expect(content, contains('release {'));
      
      // Verify code shrinking is enabled
      expect(content, contains('isMinifyEnabled = true'));
      expect(content, contains('isShrinkResources = true'));
    });

    test('APK splits are configured for multiple ABIs', () {
      final buildFile = File('android/app/build.gradle.kts');
      final content = buildFile.readAsStringSync();
      
      // Verify ABI splits are enabled
      expect(content, contains('splits'));
      expect(content, contains('abi'));
      
      // Verify common ABIs are included
      expect(content, contains('armeabi-v7a'));
      expect(content, contains('arm64-v8a'));
      expect(content, contains('x86_64'));
    });
  });

  group('Release Build Documentation', () {
    test('key.properties.template includes security warnings', () {
      final templateFile = File('android/key.properties.template');
      final content = templateFile.readAsStringSync();
      
      // Verify security warnings are present
      expect(content.toLowerCase(), contains('never commit'));
      expect(content.toLowerCase(), contains('secure'));
    });

    test('proguard-rules.pro includes documentation', () {
      final proguardFile = File('android/app/proguard-rules.pro');
      final content = proguardFile.readAsStringSync();
      
      // Verify it has comments explaining the rules
      expect(content, contains('#'));
      expect(content.length, greaterThan(500));
    });
  });

  group('Build Commands Documentation', () {
    test('documents release APK build command', () {
      // This test documents the expected build commands
      // Actual testing would require running the builds
      
      const expectedCommands = [
        'flutter build apk --release',
        'flutter build appbundle --release',
      ];
      
      // Verify we know what commands to run
      expect(expectedCommands.length, equals(2));
    });

    test('documents expected output locations', () {
      const expectedOutputs = [
        'build/app/outputs/flutter-apk/app-release.apk',
        'build/app/outputs/bundle/release/app-release.aab',
      ];
      
      // Verify we know where outputs will be
      expect(expectedOutputs.length, equals(2));
    });
  });

  group('Signing Key Generation', () {
    test('documents keytool command for generating keystore', () {
      const keytoolCommand = 'keytool -genkey -v -keystore ~/upload-keystore.jks '
          '-keyalg RSA -keysize 2048 -validity 10000 -alias upload';
      
      // Verify the command is documented
      expect(keytoolCommand, contains('keytool'));
      expect(keytoolCommand, contains('-genkey'));
      expect(keytoolCommand, contains('-keyalg RSA'));
      expect(keytoolCommand, contains('-keysize 2048'));
    });

    test('recommends Play App Signing', () {
      final templateFile = File('android/key.properties.template');
      final content = templateFile.readAsStringSync();
      
      // Should mention Play App Signing
      expect(content, contains('Play App Signing'));
    });
  });
}
