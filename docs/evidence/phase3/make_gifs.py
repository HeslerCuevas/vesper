"""Turns the PNG frames written by app/test/evidence/phase3_test.dart into GIFs.

    cd app
    VESPER_EVIDENCE_DIR=../docs/evidence/phase3 flutter test test/evidence/phase3_test.dart
    python ../docs/evidence/phase3/make_gifs.py

Needs Pillow. The `frames/` folder is deleted afterwards: only the GIFs and stills are kept.

Frame pacing: the Ash Dissolve frames are rendered 40 ms apart and played at 40 ms per frame
(25 fps), so the GIF runs at the speed of the app. A GIF stores delays in hundredths of a
second, so 40 ms is exact; 50 ms or 30 fps would be rounded.

Palette: a GIF has 256 colors, and the dark gradients of this design band badly when they are
squeezed into them. Two measures keep it clean:

* ONE shared palette for every frame, built from several full frames, so no color shimmers
  between frames the way per-frame palettes do.
* ORDERED dithering: a fixed 8x8 Bayer pattern is added to every frame before it is mapped to
  the palette. The pattern is the same on every frame, so pixels that do not change between
  frames map to the same index (no shimmer, and the file stays small), while the gradients
  break up into a fine, still grain instead of visible bands. Error-diffusion dithering
  would crawl from frame to frame.
"""

from __future__ import annotations

import shutil
from pathlib import Path

from PIL import Image, ImageChops

HERE = Path(__file__).parent
FRAMES = HERE / "frames"

# (frames folder, output name, milliseconds per frame)
JOBS = [
    ("ember", "ember-breathing-1280x720.gif", 250),
    ("ash-full", "ash_dissolve.gif", 40),
    ("ash-reduced", "ash-dissolve-reduced-motion-1280x720.gif", 40),
]

# How far the Bayer pattern moves a channel, in levels of 255 (peak to peak).
DITHER_LEVELS = 6


def bayer_8x8() -> list[list[int]]:
    m = [[0, 2], [3, 1]]
    size = 2
    while size < 8:
        nxt = [[0] * (size * 2) for _ in range(size * 2)]
        for y in range(size):
            for x in range(size):
                v = m[y][x] * 4
                nxt[y][x] = v
                nxt[y][x + size] = v + 2
                nxt[y + size][x] = v + 3
                nxt[y + size][x + size] = v + 1
        m, size = nxt, size * 2
    return m


def pattern(size: tuple[int, int]) -> Image.Image:
    """A tiled Bayer pattern centred on mid grey, so adding it and subtracting 128 is neutral."""
    matrix = bayer_8x8()
    tile = Image.new("RGB", (8, 8))
    for y in range(8):
        for x in range(8):
            level = round(128 + ((matrix[y][x] + 0.5) / 64 - 0.5) * DITHER_LEVELS)
            tile.putpixel((x, y), (level, level, level))
    out = Image.new("RGB", size)
    for y in range(0, size[1], 8):
        for x in range(0, size[0], 8):
            out.paste(tile, (x, y))
    return out


def build(folder: str, name: str, duration: int) -> None:
    paths = sorted((FRAMES / folder).glob("*.png"))
    if not paths:
        raise SystemExit(f"no frames in {FRAMES / folder}")
    images = [Image.open(p).convert("RGB") for p in paths]
    grain = pattern(images[0].size)
    dithered = [ImageChops.add(im, grain, scale=1.0, offset=-128) for im in images]

    # One palette for the whole animation, from frames spread across it.
    picks = sorted({0, len(dithered) // 4, len(dithered) // 2, 3 * len(dithered) // 4, len(dithered) - 1})
    width, height = dithered[0].size
    stack = Image.new("RGB", (width, height * len(picks)))
    for slot, index in enumerate(picks):
        stack.paste(dithered[index], (0, slot * height))
    palette = stack.quantize(colors=255, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)

    frames = [im.quantize(palette=palette, dither=Image.Dither.NONE) for im in dithered]
    frames[0].save(
        HERE / name,
        save_all=True,
        append_images=frames[1:],
        duration=duration,
        loop=0,
        optimize=False,
        disposal=1,
    )
    size = (HERE / name).stat().st_size / 1024
    print(f"{name}: {len(frames)} frames at {duration} ms, {width}x{height}, {size:.0f} KB")


def main() -> None:
    for job in JOBS:
        build(*job)
    shutil.rmtree(FRAMES)
    legacy = HERE / "ash-dissolve-1280x720.gif"
    if legacy.exists():
        legacy.unlink()


if __name__ == "__main__":
    main()
