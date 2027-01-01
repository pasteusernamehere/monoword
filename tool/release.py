#!/usr/bin/env python3
"""Prepares, builds and checks a release. docs/RELEASING.md has the steps.

    tool/release.py prepare 1.1.0   raise the version on a new branch
    tool/release.py build           test, build, sign and check
    tool/release.py set-secrets     copy the signing key to GitHub

GitHub Actions also uses `check-tag`, `notes` and `write-key`.
Needs Python 3.10, Flutter and the Android SDK, but no packages.
"""

import argparse
import base64
import datetime
import hashlib
import os
import re
import shutil
import subprocess
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUTPUT = ROOT / 'build/release'
KEY_PROPERTIES = ROOT / 'android/key.properties'
REPOSITORY = 'https://github.com/pasteusernamehere/monoword'
DEBUG_CERTIFICATE = 'Android Debug'
SECRETS = ('ANDROID_KEYSTORE_BASE64', 'ANDROID_STORE_PASSWORD',
           'ANDROID_KEY_ALIAS', 'ANDROID_KEY_PASSWORD')

VERSION = re.compile(r'(\d+)\.(\d+)\.(\d+)')
PUBSPEC_VERSION = re.compile(r'^version: (\d+\.\d+\.\d+)\+(\d+)$', re.M)
APP_VERSION = re.compile(r"^const appVersion = '(.+)';$", re.M)


class ReleaseError(Exception):
    """A reason to stop, in words for the person who runs the script."""


# Editing the version and the changelog


def parse_version(text):
    match = VERSION.fullmatch(text)
    if not match:
        raise ReleaseError(f'"{text}" is not a version such as 1.1.0.')
    return tuple(int(part) for part in match.groups())


def read_version(pubspec):
    """Returns the version name and the build number in pubspec.yaml."""
    match = PUBSPEC_VERSION.search(pubspec)
    if not match:
        raise ReleaseError('pubspec.yaml has no version such as 1.1.0+2.')
    return match[1], int(match[2])


def raise_pubspec(pubspec, version):
    """Sets the version and raises the build number, which Google Play needs."""
    current, build = read_version(pubspec)
    if parse_version(version) <= parse_version(current):
        raise ReleaseError(f'{version} is not higher than {current}.')
    return PUBSPEC_VERSION.sub(f'version: {version}+{build + 1}', pubspec)


def raise_app_version(source, version):
    result, count = APP_VERSION.subn(f"const appVersion = '{version}';", source)
    if count != 1:
        raise ReleaseError('lib/app/version.dart has no appVersion.')
    return result


def notes(changelog, version):
    """The entries of a version in CHANGELOG.md."""
    match = re.search(
        rf'^## \[{re.escape(version)}\].*?\n(.*?)(?=^## \[|^\[[^\]]+\]: |\Z)',
        changelog, re.M | re.S)
    if not match:
        raise ReleaseError(f'CHANGELOG.md has no section for {version}.')
    return match[1].strip()


def release_changelog(changelog, version, date):
    """Moves the unreleased entries to a section for the version."""
    if not notes(changelog, 'Unreleased'):
        raise ReleaseError('CHANGELOG.md has nothing under "Unreleased".')
    link = re.search(
        r'^\[Unreleased\]: .*/compare/(v.+)\.\.\.HEAD$', changelog, re.M)
    if not link:
        raise ReleaseError('CHANGELOG.md has no link for "Unreleased".')

    changelog = changelog.replace(
        link[0],
        f'[Unreleased]: {REPOSITORY}/compare/v{version}...HEAD\n'
        f'[{version}]: {REPOSITORY}/compare/{link[1]}...v{version}')
    return changelog.replace(
        '## [Unreleased]\n', f'## [Unreleased]\n\n## [{version}] - {date}\n', 1)


# Signing


def key_properties(store_file, store_password, alias, key_password):
    """The contents of android/key.properties."""
    def escape(value):
        # Java reads a backslash as an escape and drops leading spaces.
        value = value.replace('\\', '\\\\')
        return re.sub(r'^(?=\s)', r'\\', value)

    return ''.join(f'{name}={escape(value)}\n' for name, value in (
        ('storeFile', store_file),
        ('storePassword', store_password),
        ('keyAlias', alias),
        ('keyPassword', key_password),
    ))


def read_key_properties(text):
    """The values in android/key.properties, in the order of its template."""
    found = {}
    for line in text.splitlines():
        name, separator, value = line.partition('=')
        name = name.strip()
        if not separator or name.startswith(('#', '!')):
            continue
        # Java gives these escapes, and a backslash at the end, a meaning.
        if re.search(r'(?<!\\)(\\\\)*\\([utnrf]|$)', value):
            raise ReleaseError(
                f'{name} in key.properties has an escape that this script does '
                'not read. Write a backslash as two.')
        found[name] = re.sub(r'\\(.)', r'\1', value.lstrip())

    names = ('storeFile', 'storePassword', 'keyAlias', 'keyPassword')
    missing = [name for name in names if not found.get(name)]
    if missing:
        raise ReleaseError(f'key.properties has no {", ".join(missing)}.')
    return {name: found[name] for name in names}


def write_private(path, data):
    """Writes a file that only its owner may read, and never replaces one."""
    descriptor = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    with open(descriptor, 'wb') as file:
        file.write(data)


# Running other programs


def run(*command, cwd=ROOT):
    print('$', ' '.join(map(str, command)), flush=True)
    if subprocess.run(command, cwd=cwd).returncode != 0:
        raise ReleaseError(f'"{" ".join(map(str, command))}" failed.')


def output_of(*command, env=None):
    result = subprocess.run(
        command, cwd=ROOT, env=env, capture_output=True, text=True)
    if result.returncode != 0:
        raise ReleaseError(
            f'"{Path(command[0]).name}" failed:\n{result.stderr.strip()}')
    return result.stdout


def require_clean_tree():
    if output_of('git', 'status', '--porcelain'):
        raise ReleaseError('There are uncommitted changes. Commit them first.')


def build_tool(name):
    """A program from the newest stable build tools of the Android SDK."""
    sdk = os.environ.get('ANDROID_HOME') or os.environ.get('ANDROID_SDK_ROOT')
    local = ROOT / 'android/local.properties'
    if not sdk and local.exists():
        match = re.search(r'^sdk\.dir=(.+)$', local.read_text(), re.M)
        sdk = match and match[1]
    if not sdk:
        raise ReleaseError('Set ANDROID_HOME to the folder of the Android SDK.')
    versions = [
        folder for folder in (Path(sdk) / 'build-tools').glob('*')
        if VERSION.fullmatch(folder.name) and (folder / name).exists()
    ]
    if not versions:
        raise ReleaseError(f'The Android SDK has no build tools with {name}.')
    return max(versions, key=lambda folder: parse_version(folder.name)) / name


def java_environment():
    """The environment for apksigner, which only looks for Java in PATH."""
    if shutil.which('java'):
        return None
    home = os.environ.get('JAVA_HOME')
    if not home:
        # The Java that Flutter builds with.
        match = re.search(r'Java binary at: (.+)/bin/java',
                          output_of('flutter', 'doctor', '-v'))
        if not match:
            raise ReleaseError('Java was not found. Set JAVA_HOME.')
        home = match[1]
    return {**os.environ, 'PATH': f'{home}/bin{os.pathsep}{os.environ["PATH"]}'}


# Checking what was built


def check_certificate(name, certificate):
    if DEBUG_CERTIFICATE in certificate:
        raise ReleaseError(f'{name} is signed with the debug key.')


def check_apk(path, version, java):
    """Stops if the APK must not be published."""
    check_certificate(path.name, output_of(
        build_tool('apksigner'), 'verify', '--print-certs', path, env=java))

    aapt = build_tool('aapt2')
    manifest = output_of(aapt, 'dump', 'badging', path)
    if f"versionName='{version}'" not in manifest:
        raise ReleaseError(f'{path.name} is not version {version}.')
    if 'application-debuggable' in manifest:
        raise ReleaseError(f'{path.name} can be debugged.')
    if 'android.permission.INTERNET' in output_of(
            aapt, 'dump', 'permissions', path):
        raise ReleaseError(f'{path.name} may use the internet.')


def check_bundle(path):
    with zipfile.ZipFile(path) as bundle:
        signatures = [
            name for name in bundle.namelist()
            if re.fullmatch(r'META-INF/[^/]+\.(RSA|EC|DSA)', name)
        ]
        if not signatures:
            raise ReleaseError(f'{path.name} is not signed.')
        for name in signatures:
            result = subprocess.run(
                ['openssl', 'pkcs7', '-inform', 'DER', '-print_certs', '-noout'],
                input=bundle.read(name), capture_output=True)
            if result.returncode != 0:
                raise ReleaseError(f'The signature of {path.name} is unreadable.')
            check_certificate(path.name, result.stdout.decode())


def checksums(folder):
    """The checksums of the APKs, for `sha256sum -c`.

    The bundle goes to Google Play only, so it would be reported as missing.
    """
    return ''.join(
        f'{hashlib.sha256(apk.read_bytes()).hexdigest()}  {apk.name}\n'
        for apk in sorted(folder.glob('*.apk')))


# Commands


def prepare(version):
    parse_version(version)
    require_clean_tree()
    if output_of('git', 'branch', '--show-current').strip() != 'main':
        raise ReleaseError('Start from main: git switch main && git pull')

    # Everything is checked before anything is written.
    today = datetime.date.today().isoformat()
    edits = {
        'pubspec.yaml': lambda text: raise_pubspec(text, version),
        'lib/app/version.dart': lambda text: raise_app_version(text, version),
        'CHANGELOG.md': lambda text: release_changelog(text, version, today),
    }
    results = {
        ROOT / path: edit((ROOT / path).read_text(encoding='utf-8'))
        for path, edit in edits.items()
    }
    run('git', 'switch', '-c', f'chore/release-{version}')
    for path, text in results.items():
        path.write_text(text, encoding='utf-8')
    run('git', 'commit', '-m', f'chore: release {version}', '--', *edits)
    print(f'\nReview it with "git show", push the branch and open a pull request.'
          f'\nAfter merging it: git tag v{version} on main, and push the tag.')


def build(skip_tests):
    require_clean_tree()
    if not KEY_PROPERTIES.exists():
        raise ReleaseError(
            'android/key.properties is missing, so the release would be signed '
            'with the debug key. See docs/RELEASING.md.')
    version, number = read_version((ROOT / 'pubspec.yaml').read_text())
    java = java_environment()

    if not skip_tests:
        run('flutter', 'analyze')
        run('flutter', 'test')
    run('flutter', 'build', 'appbundle', '--release')
    run('flutter', 'build', 'apk', '--release', '--split-per-abi')

    built = ROOT / 'build/app/outputs'
    bundle = built / 'bundle/release/app-release.aab'
    apks = sorted((built / 'flutter-apk').glob('app-*-release.apk'))
    if not apks:
        raise ReleaseError('Flutter built no APKs.')
    check_bundle(bundle)
    for apk in apks:
        check_apk(apk, version, java)

    shutil.rmtree(OUTPUT, ignore_errors=True)
    OUTPUT.mkdir(parents=True)
    for path in [bundle, *apks]:
        abi = path.name.removeprefix('app-').removesuffix(path.suffix)
        abi = abi.removesuffix('release').strip('-')
        name = '-'.join(filter(None, ('monoword', version, abi))) + path.suffix
        shutil.copy2(path, OUTPUT / name)
    (OUTPUT / 'SHA256SUMS').write_text(checksums(OUTPUT))
    print(f'\nVersion {version}, build {number}, is in {OUTPUT}')


def check_tag(tag):
    version, _ = read_version((ROOT / 'pubspec.yaml').read_text())
    if tag != f'v{version}':
        raise ReleaseError(f'The tag {tag} does not match version {version}.')
    if not notes((ROOT / 'CHANGELOG.md').read_text(encoding='utf-8'), version):
        raise ReleaseError(f'CHANGELOG.md says nothing about {version}.')


def write_key(store_file):
    """Writes the signing key from the secrets of GitHub Actions."""
    missing = [name for name in SECRETS if not os.environ.get(name)]
    if missing:
        raise ReleaseError(f'These secrets are not set: {", ".join(missing)}')
    keystore, *values = (os.environ[name] for name in SECRETS)
    store_file = Path(store_file).resolve()
    write_private(store_file, base64.b64decode(keystore))
    write_private(
        KEY_PROPERTIES, key_properties(str(store_file), *values).encode())


def set_secrets():
    """Copies the signing key to the secrets that `write-key` reads."""
    if not KEY_PROPERTIES.exists():
        raise ReleaseError(
            'android/key.properties is missing. See docs/RELEASING.md.')
    store_file, *values = read_key_properties(
        KEY_PROPERTIES.read_text(encoding='utf-8')).values()
    # Gradle looks for a relative path in the folder of the app module.
    store_file = ROOT / 'android/app' / store_file
    if not store_file.exists():
        raise ReleaseError(f'The keystore {store_file} does not exist.')

    secrets = [base64.b64encode(store_file.read_bytes()),
               *(value.encode() for value in values)]
    for name, secret in zip(SECRETS, secrets):
        # Through standard input, since other users can see the arguments.
        result = subprocess.run(
            ['gh', 'secret', 'set', name, '--env', 'release'],
            cwd=ROOT, input=secret)
        if result.returncode != 0:
            raise ReleaseError(f'GitHub did not accept {name}.')
        print(f'Stored {name}.')


def main():
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    commands = parser.add_subparsers(dest='command', required=True)
    commands.add_parser('prepare').add_argument('version')
    commands.add_parser('build').add_argument(
        '--skip-tests', action='store_true',
        help='only if they have just passed for this commit')
    commands.add_parser('set-secrets')
    commands.add_parser('check-tag').add_argument('tag')
    commands.add_parser('notes').add_argument('version')
    commands.add_parser('write-key').add_argument('store_file')
    args = parser.parse_args()

    try:
        match args.command:
            case 'prepare':
                prepare(args.version)
            case 'build':
                build(args.skip_tests)
            case 'set-secrets':
                set_secrets()
            case 'check-tag':
                check_tag(args.tag)
            case 'notes':
                changelog = (ROOT / 'CHANGELOG.md').read_text(encoding='utf-8')
                print(notes(changelog, args.version))
            case 'write-key':
                write_key(args.store_file)
    except ReleaseError as error:
        sys.exit(f'Stopped: {error}')


if __name__ == '__main__':
    main()
