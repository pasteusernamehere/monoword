# MonoWord brand artwork

The files here are the sources of every icon, splash image and store image in
this repository. Do not edit the generated images; change the source and run

```bash
python3 tool/generate_icons.py          # write all images
python3 tool/generate_icons.py --check  # only verify that the artwork is centred
```

The script needs Google Chrome (or Chromium) and the Python packages Pillow and
NumPy.

| File | Used for |
|---|---|
| `monoword-light.svg` | App icon: iOS, macOS, Windows, web, old Android versions, About screen |
| `monoword-dark.svg` | About screen in dark themes |
| `monoword-foreground-light.svg` | Android adaptive icon, splash screen by day |
| `monoword-foreground-dark.svg` | Splash screen by night |
| `monoword-monochrome.svg` | Android themed icon |
| `feature-graphic.html` | Banner of the Google Play page |

The artwork stands in the exact middle of its canvas, and stays inside the
circle that Android 12 and later cut out of it. The script refuses to write
images that do not.

Colours: light background `#F2F7FF`, dark background `#071A49`, ink `#10244B` or
white, accent `#087FC7` or `#19D7F2`.
