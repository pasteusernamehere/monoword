import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Integration tests for project documentation completeness.
/// 
/// These tests verify that all required documentation files exist
/// and contain the necessary content for users and developers.
void main() {
  group('README.md', () {
    test('exists in project root', () {
      final readme = File('README.md');
      expect(readme.existsSync(), isTrue);
    });

    test('contains project description', () {
      final readme = File('README.md');
      final content = readme.readAsStringSync();
      
      expect(content, contains('RSVP Reader'));
      expect(content.toLowerCase(), contains('speed reading'));
      expect(content.toLowerCase(), contains('epub'));
    });

    test('lists key features', () {
      final readme = File('README.md');
      final content = readme.readAsStringSync();
      
      expect(content, contains('EPUB Support'));
      expect(content, contains('RSVP Reading'));
      expect(content, contains('Offline First'));
      expect(content, contains('Privacy Focused'));
    });

    test('includes installation instructions', () {
      final readme = File('README.md');
      final content = readme.readAsStringSync();
      
      expect(content, contains('Installation'));
      expect(content, contains('flutter pub get'));
      expect(content, contains('flutter run'));
    });

    test('documents project structure', () {
      final readme = File('README.md');
      final content = readme.readAsStringSync();
      
      expect(content, contains('Project Structure'));
      expect(content, contains('lib/'));
      expect(content, contains('features/'));
    });

    test('includes technology stack', () {
      final readme = File('README.md');
      final content = readme.readAsStringSync();
      
      expect(content, contains('Flutter'));
      expect(content, contains('Riverpod'));
      expect(content, contains('Drift'));
    });

    test('links to other documentation', () {
      final readme = File('README.md');
      final content = readme.readAsStringSync();
      
      expect(content, contains('USER_GUIDE.md'));
      expect(content, contains('PRIVACY_POLICY.md'));
      expect(content, contains('CHANGELOG.md'));
    });

    test('includes contributing guidelines', () {
      final readme = File('README.md');
      final content = readme.readAsStringSync();
      
      expect(content, contains('Contributing'));
      expect(content.toLowerCase(), contains('pull request'));
    });

    test('mentions license', () {
      final readme = File('README.md');
      final content = readme.readAsStringSync();
      
      expect(content, contains('License'));
      expect(content, contains('MIT'));
    });
  });

  group('USER_GUIDE.md', () {
    test('exists in docs directory', () {
      final guide = File('docs/USER_GUIDE.md');
      expect(guide.existsSync(), isTrue);
    });

    test('covers book importing', () {
      final guide = File('docs/USER_GUIDE.md');
      final content = guide.readAsStringSync();
      
      expect(content, contains('Importing Books'));
      expect(content.toLowerCase(), contains('epub'));
    });

    test('explains how to use the reader', () {
      final guide = File('docs/USER_GUIDE.md');
      final content = guide.readAsStringSync();
      
      expect(content, contains('Using the Reader'));
      expect(content, contains('Play'));
      expect(content, contains('Pause'));
    });

    test('explains RSVP and ORP concepts', () {
      final guide = File('docs/USER_GUIDE.md');
      final content = guide.readAsStringSync();
      
      expect(content, contains('RSVP'));
      expect(content, contains('ORP'));
      expect(content, contains('WPM'));
    });

    test('documents settings customization', () {
      final guide = File('docs/USER_GUIDE.md');
      final content = guide.readAsStringSync();
      
      expect(content, contains('Customizing Settings'));
      expect(content, contains('Reading Speed'));
      expect(content, contains('Font'));
    });

    test('covers bookmark usage', () {
      final guide = File('docs/USER_GUIDE.md');
      final content = guide.readAsStringSync();
      
      expect(content, contains('Bookmarks'));
      expect(content.toLowerCase(), contains('bookmark'));
    });

    test('explains statistics viewing', () {
      final guide = File('docs/USER_GUIDE.md');
      final content = guide.readAsStringSync();
      
      expect(content, contains('Statistics'));
      expect(content.toLowerCase(), contains('reading time'));
    });

    test('includes troubleshooting section', () {
      final guide = File('docs/USER_GUIDE.md');
      final content = guide.readAsStringSync();
      
      expect(content, contains('Troubleshooting'));
      expect(content.toLowerCase(), contains('problem'));
    });

    test('provides tips for speed reading', () {
      final guide = File('docs/USER_GUIDE.md');
      final content = guide.readAsStringSync();
      
      expect(content.toLowerCase(), contains('tips'));
      expect(content.toLowerCase(), contains('speed reading'));
    });
  });

  group('PRIVACY_POLICY.md', () {
    test('exists in docs directory', () {
      final policy = File('docs/PRIVACY_POLICY.md');
      expect(policy.existsSync(), isTrue);
    });

    test('emphasizes no data collection', () {
      final policy = File('docs/PRIVACY_POLICY.md');
      final content = policy.readAsStringSync();
      
      expect(content.toLowerCase(), contains('no data collection'));
      expect(content.toLowerCase(), contains('does not collect'));
    });

    test('explains offline-first design', () {
      final policy = File('docs/PRIVACY_POLICY.md');
      final content = policy.readAsStringSync();
      
      expect(content.toLowerCase(), contains('offline'));
      expect(content.toLowerCase(), contains('local'));
    });

    test('mentions local storage only', () {
      final policy = File('docs/PRIVACY_POLICY.md');
      final content = policy.readAsStringSync();
      
      expect(content.toLowerCase(), contains('local storage'));
      expect(content.toLowerCase(), contains('device'));
    });

    test('states no analytics or tracking', () {
      final policy = File('docs/PRIVACY_POLICY.md');
      final content = policy.readAsStringSync();
      
      expect(content.toLowerCase(), contains('analytics'));
      expect(content.toLowerCase(), contains('tracking'));
    });

    test('mentions no account required', () {
      final policy = File('docs/PRIVACY_POLICY.md');
      final content = policy.readAsStringSync();
      
      expect(content.toLowerCase(), contains('account'));
      expect(content, contains('No'));
    });

    test('includes open source commitment', () {
      final policy = File('docs/PRIVACY_POLICY.md');
      final content = policy.readAsStringSync();
      
      expect(content.toLowerCase(), contains('open source'));
      expect(content.toLowerCase(), contains('transparent'));
    });

    test('has last updated date', () {
      final policy = File('docs/PRIVACY_POLICY.md');
      final content = policy.readAsStringSync();
      
      expect(content, contains('Last Updated'));
    });

    test('covers children privacy', () {
      final policy = File('docs/PRIVACY_POLICY.md');
      final content = policy.readAsStringSync();
      
      expect(content.toLowerCase(), contains('children'));
    });

    test('mentions international compliance', () {
      final policy = File('docs/PRIVACY_POLICY.md');
      final content = policy.readAsStringSync();
      
      expect(content, contains('GDPR'));
      expect(content, contains('CCPA'));
    });
  });

  group('CHANGELOG.md', () {
    test('exists in project root', () {
      final changelog = File('CHANGELOG.md');
      expect(changelog.existsSync(), isTrue);
    });

    test('follows Keep a Changelog format', () {
      final changelog = File('CHANGELOG.md');
      final content = changelog.readAsStringSync();
      
      expect(content, contains('Keep a Changelog'));
      expect(content, contains('Semantic Versioning'));
    });

    test('documents version 1.0.0', () {
      final changelog = File('CHANGELOG.md');
      final content = changelog.readAsStringSync();
      
      expect(content, contains('1.0.0'));
      expect(content, contains('Initial Release'));
    });

    test('lists major features', () {
      final changelog = File('CHANGELOG.md');
      final content = changelog.readAsStringSync();
      
      expect(content, contains('EPUB Import'));
      expect(content, contains('RSVP Reading'));
      expect(content, contains('Bookmarks'));
    });

    test('mentions privacy features', () {
      final changelog = File('CHANGELOG.md');
      final content = changelog.readAsStringSync();
      
      expect(content.toLowerCase(), contains('privacy'));
      expect(content.toLowerCase(), contains('no data collection'));
    });

    test('includes platform support info', () {
      final changelog = File('CHANGELOG.md');
      final content = changelog.readAsStringSync();
      
      expect(content, contains('Android'));
      expect(content, contains('iOS'));
    });

    test('has date for version release', () {
      final changelog = File('CHANGELOG.md');
      final content = changelog.readAsStringSync();
      
      // Should have a date in YYYY-MM-DD format
      expect(RegExp(r'\d{4}-\d{2}-\d{2}').hasMatch(content), isTrue);
    });

    test('mentions accessibility features', () {
      final changelog = File('CHANGELOG.md');
      final content = changelog.readAsStringSync();
      
      expect(content, contains('Accessibility'));
      expect(content, contains('Screen Reader'));
    });
  });

  group('Documentation Cross-References', () {
    test('README links to all other docs', () {
      final readme = File('README.md');
      final content = readme.readAsStringSync();
      
      expect(content, contains('USER_GUIDE.md'));
      expect(content, contains('PRIVACY_POLICY.md'));
      expect(content, contains('CHANGELOG.md'));
    });

    test('docs directory exists', () {
      final docsDir = Directory('docs');
      expect(docsDir.existsSync(), isTrue);
    });

    test('architecture directory exists', () {
      final archDir = Directory('docs/architecture');
      expect(archDir.existsSync(), isTrue);
    });
  });
}
