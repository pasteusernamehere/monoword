"""Run with: python3 -m unittest discover tool -p '*_test.py'"""

import base64
import hashlib
import os
import stat
import tempfile
import unittest
from pathlib import Path
from unittest import mock

import release

CHANGELOG = '''# Changelog

## [Unreleased]

### Added

- Something new.

## [1.0.0] - 2026-12-31

The first release.

[Unreleased]: https://github.com/pasteusernamehere/monoword/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/pasteusernamehere/monoword/releases/tag/v1.0.0
'''


class VersionTest(unittest.TestCase):
    PUBSPEC = 'name: monoword\nversion: 1.9.0+7\n'

    def test_raises_the_version_and_the_build_number(self):
        self.assertEqual(release.raise_pubspec(self.PUBSPEC, '1.10.0'),
                         'name: monoword\nversion: 1.10.0+8\n')

    def test_refuses_a_version_that_is_not_higher_or_not_a_version(self):
        for version in ('1.9.0', '1.8.9', '2.0', 'v2.0.0', '2.0.0+9'):
            with self.subTest(version), self.assertRaises(release.ReleaseError):
                release.raise_pubspec(self.PUBSPEC, version)

    def test_raises_the_version_shown_in_the_app(self):
        source = (release.ROOT / 'lib/app/version.dart').read_text()
        self.assertIn("const appVersion = '9.8.7';",
                      release.raise_app_version(source, '9.8.7'))


class ChangelogTest(unittest.TestCase):
    def test_moves_the_entries_to_the_version(self):
        result = release.release_changelog(CHANGELOG, '1.1.0', '2027-01-15')
        self.assertIn('## [Unreleased]\n\n## [1.1.0] - 2027-01-15\n\n### Added',
                      result)
        self.assertEqual(release.notes(result, 'Unreleased'), '')
        self.assertEqual(release.notes(result, '1.1.0'),
                         '### Added\n\n- Something new.')
        self.assertEqual(release.notes(result, '1.0.0'), 'The first release.')
        self.assertIn('/compare/v1.1.0...HEAD\n[1.1.0]: '
                      f'{release.REPOSITORY}/compare/v1.0.0...v1.1.0\n[1.0.0]: ',
                      result)

    def test_refuses_an_empty_release(self):
        released = release.release_changelog(CHANGELOG, '1.1.0', '2027-01-15')
        with self.assertRaises(release.ReleaseError):
            release.release_changelog(released, '1.2.0', '2027-01-16')

    def test_the_real_changelog_can_be_released(self):
        changelog = (release.ROOT / 'CHANGELOG.md').read_text(encoding='utf-8')
        # Right after a release there is nothing to release.
        if release.notes(changelog, 'Unreleased'):
            result = release.release_changelog(changelog, '99.0.0', '2099-01-01')
            self.assertTrue(release.notes(result, '99.0.0'))


class SigningTest(unittest.TestCase):
    def test_escapes_what_java_would_change(self):
        self.assertEqual(
            release.key_properties('/tmp/k.jks', r'a\b=c#d', 'upload', ' x'),
            'storeFile=/tmp/k.jks\nstorePassword=a\\\\b=c#d\n'
            'keyAlias=upload\nkeyPassword=\\ x\n')

    def test_writes_the_key_for_its_owner_only_and_never_over_another(self):
        secrets = {
            'ANDROID_KEYSTORE_BASE64': base64.b64encode(b'key').decode(),
            'ANDROID_STORE_PASSWORD': 'a', 'ANDROID_KEY_ALIAS': 'b',
            'ANDROID_KEY_PASSWORD': 'c',
        }
        with tempfile.TemporaryDirectory() as folder:
            properties = Path(folder, 'key.properties')
            store = Path(folder, 'upload.jks')
            with (mock.patch.object(release, 'KEY_PROPERTIES', properties),
                  mock.patch.dict(os.environ, secrets)):
                release.write_key(store)
                self.assertEqual(store.read_bytes(), b'key')
                for path in (store, properties):
                    self.assertEqual(stat.S_IMODE(path.stat().st_mode), 0o600)
                with self.assertRaises(FileExistsError):
                    release.write_key(store)

    def test_names_the_missing_secrets(self):
        with (mock.patch.dict(os.environ, {'ANDROID_KEY_ALIAS': 'b'}, clear=True),
              self.assertRaisesRegex(release.ReleaseError, 'KEYSTORE_BASE64')):
            release.write_key('unused.jks')

    def test_reads_back_the_key_properties_it_writes(self):
        values = ('/a b/c.jks', r' pa\ss=#:!', 'upload', 'ö word ')
        text = release.key_properties(*values)
        self.assertEqual(
            tuple(release.read_key_properties('# Comment\n\n' + text).values()),
            values)

    def test_names_the_missing_key_properties(self):
        with self.assertRaisesRegex(release.ReleaseError, 'keyAlias, keyPassword'):
            release.read_key_properties('storeFile=a\nstorePassword=b\nkeyAlias=\n')

    def test_refuses_an_escape_it_would_read_differently_than_java(self):
        with self.assertRaisesRegex(release.ReleaseError, 'storePassword') as caught:
            release.read_key_properties('storePassword=hunter\\u0032\n')
        self.assertNotIn('hunter', str(caught.exception))

    def test_sends_the_key_to_github_without_showing_it(self):
        with tempfile.TemporaryDirectory() as folder:
            store = Path(folder, 'upload.jks')
            store.write_bytes(b'key')
            properties = Path(folder, 'key.properties')
            properties.write_text(
                release.key_properties(str(store), 'pass1', 'upload', 'pass2'))
            with (mock.patch.object(release, 'KEY_PROPERTIES', properties),
                  mock.patch.object(release.subprocess, 'run') as run,
                  mock.patch('builtins.print') as printed):
                run.return_value.returncode = 0
                release.set_secrets()

        sent = {call.args[0][3]: call.kwargs['input'] for call in run.mock_calls
                if call.args}
        self.assertEqual(sent, {
            'ANDROID_KEYSTORE_BASE64': base64.b64encode(b'key'),
            'ANDROID_STORE_PASSWORD': b'pass1',
            'ANDROID_KEY_ALIAS': b'upload',
            'ANDROID_KEY_PASSWORD': b'pass2',
        })
        commands = str([call.args for call in run.mock_calls])
        for password in ('pass1', 'pass2'):
            self.assertNotIn(password, commands + str(printed.mock_calls))

    def test_refuses_the_debug_certificate(self):
        with self.assertRaisesRegex(release.ReleaseError, 'debug key'):
            release.check_certificate('a.apk', 'CN=Android Debug, O=Android, C=US')
        release.check_certificate('a.apk', 'CN=Scott Morton')

    def test_java_is_put_where_apksigner_looks_for_it(self):
        with (mock.patch.dict(os.environ, {'JAVA_HOME': '/jdk', 'PATH': '/bin'},
                              clear=True),
              mock.patch.object(release.shutil, 'which', return_value=None)):
            self.assertEqual(release.java_environment()['PATH'],
                             f'/jdk/bin{os.pathsep}/bin')


class ChecksumTest(unittest.TestCase):
    def test_lists_only_the_files_of_the_github_release(self):
        with tempfile.TemporaryDirectory() as folder:
            for name in ('b.apk', 'a.apk', 'monoword.aab'):
                Path(folder, name).write_bytes(b'')
            empty = hashlib.sha256(b'').hexdigest()
            self.assertEqual(release.checksums(Path(folder)),
                             f'{empty}  a.apk\n{empty}  b.apk\n')


if __name__ == '__main__':
    unittest.main()
