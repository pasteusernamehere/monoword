#!/usr/bin/env python3
"""Generates every app icon, splash image and store image from assets/branding.

Needs Google Chrome or Chromium, Pillow and NumPy. See
assets/branding/README.md.
"""

import json
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
BRANDING = ROOT / 'assets/branding'
ANDROID = ROOT / 'android/app/src/main/res'
STORE = ROOT / 'store/google-play'
MASTER_SIZE = 2048

# Android guarantees to show this radius, as a share of the canvas: 33 of 108 dp
# for launcher icons, and a third for the splash screen since Android 12.
SAFE_RADIUS = 33 / 108

DENSITIES = {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}


def render(name, square=False):
    """Renders an SVG to a large transparent image."""
    svg = (BRANDING / f'{name}.svg').read_text()
    svg = re.sub(r'width="480" height="480" viewBox',
                 f'width="{MASTER_SIZE}" height="{MASTER_SIZE}" viewBox',
                 svg, count=1)
    if square:
        svg = svg.replace('rx="108"', 'rx="0"')

    return screenshot(
        f'<style>*{{margin:0}}svg{{display:block}}</style>{svg}',
        MASTER_SIZE, MASTER_SIZE)


def feature_graphic():
    """Renders the banner of the store page."""
    page = (BRANDING / 'feature-graphic.html').read_text()
    artwork = (BRANDING / 'monoword-foreground-dark.svg').read_text()
    return screenshot(page.replace('<!-- artwork -->', artwork), 1024, 500)


def screenshot(html, width, height):
    """Renders a page in a browser."""
    browsers = ('google-chrome', 'chromium', 'chromium-browser')
    chrome = next(filter(None, map(shutil.which, browsers)), None)
    if chrome is None:
        sys.exit('Google Chrome or Chromium is needed to render the artwork.')

    with tempfile.TemporaryDirectory() as folder:
        page, shot = Path(folder, 'page.html'), Path(folder, 'shot.png')
        page.write_text(html)
        subprocess.run(
            [chrome, '--headless', '--disable-gpu', '--hide-scrollbars',
             f'--user-data-dir={folder}/profile',
             '--default-background-color=00000000',
             f'--window-size={width},{height}',
             f'--screenshot={shot}', page.as_uri()],
            check=True, capture_output=True, timeout=60)
        return Image.open(shot).convert('RGBA')


def check(name, image):
    """Fails unless the artwork is centred and inside the safe circle."""
    alpha = np.asarray(image.resize((512, 512), Image.LANCZOS))[..., 3]
    ys, xs = np.nonzero(alpha > 8)
    center = 511 / 2
    dx = (xs.min() + xs.max()) / 2 - center
    dy = (ys.min() + ys.max()) / 2 - center
    radius = np.hypot(xs - center, ys - center).max() / 512
    print(f'{name}: off centre by {dx:+.1f}, {dy:+.1f} px of 512; '
          f'radius {radius:.3f} (at most {SAFE_RADIUS:.3f})')
    if max(abs(dx), abs(dy)) > 0.5 or radius > SAFE_RADIUS:
        sys.exit(f'{name}.svg is not centred or leaves the safe circle.')


def save(image, path, size, opaque=False):
    size = round(size)
    result = image.resize((size, size), Image.LANCZOS)
    if opaque:  # iOS rejects icons with transparency.
        result = result.convert('RGB')
    path.parent.mkdir(parents=True, exist_ok=True)
    result.save(path, optimize=True)


def inset(image, share):
    """Shrinks the image on its canvas."""
    size = round(MASTER_SIZE * share)
    canvas = Image.new('RGBA', image.size)
    offset = (MASTER_SIZE - size) // 2
    canvas.paste(image.resize((size, size), Image.LANCZOS), (offset, offset))
    return canvas


def main():
    foregrounds = {
        name: render(name) for name in
        ('monoword-foreground-light', 'monoword-foreground-dark',
         'monoword-monochrome')
    }
    for name, image in foregrounds.items():
        check(name, image)
    if '--check' in sys.argv:
        return

    light, dark, monochrome = foregrounds.values()
    icon = render('monoword-light')
    square = render('monoword-light', square=True)

    for density, scale in DENSITIES.items():
        mipmap = ANDROID / f'mipmap-{density}'
        save(icon, mipmap / 'ic_launcher.png', 48 * scale)
        save(light, mipmap / 'ic_launcher_foreground.png', 108 * scale)
        save(monochrome, mipmap / 'ic_launcher_monochrome.png', 108 * scale)
        # 288 dp is what Android 12 and later scale a splash icon to.
        save(light, ANDROID / f'drawable-{density}/splash_icon.png',
             288 * scale)
        save(dark, ANDROID / f'drawable-night-{density}/splash_icon.png',
             288 * scale)

    catalog = ROOT / 'ios/Runner/Assets.xcassets'
    icons = catalog / 'AppIcon.appiconset'
    for entry in json.loads((icons / 'Contents.json').read_text())['images']:
        size = float(entry['size'].split('x')[0]) * int(entry['scale'][0])
        save(square, icons / entry['filename'], size, opaque=True)
    for scale, suffix in ((1, ''), (2, '@2x'), (3, '@3x')):
        launch = catalog / 'LaunchImage.imageset'
        save(light, launch / f'LaunchImage{suffix}.png', 288 * scale)
        save(dark, launch / f'LaunchImageDark{suffix}.png', 288 * scale)

    # macOS icons leave a margin of about a tenth for the shadow.
    mac = inset(icon, 824 / 1024)
    for size in (16, 32, 64, 128, 256, 512, 1024):
        save(mac, ROOT / 'macos/Runner/Assets.xcassets/AppIcon.appiconset'
             / f'app_icon_{size}.png', size)

    icon.resize((256, 256), Image.LANCZOS).save(
        ROOT / 'windows/runner/resources/app_icon.ico',
        sizes=[(s, s) for s in (16, 24, 32, 48, 64, 128, 256)])

    save(icon, ROOT / 'web/favicon.png', 32)
    for size in (192, 512):
        save(icon, ROOT / f'web/icons/Icon-{size}.png', size)
        save(square, ROOT / f'web/icons/Icon-maskable-{size}.png', size)

    # Google Play rounds the corners itself.
    save(square, STORE / 'icon.png', 512)
    feature_graphic().convert('RGB').save(
        STORE / 'feature-graphic.png', optimize=True)

    # The About and licence screens.
    save(icon, ROOT / 'assets/images/app_icon_light.png', 320)
    save(render('monoword-dark'), ROOT / 'assets/images/app_icon_dark.png',
         320)


if __name__ == '__main__':
    main()
