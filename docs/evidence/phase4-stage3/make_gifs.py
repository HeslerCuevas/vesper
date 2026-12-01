"""Turns the PNG frames written by app/test/evidence/phase4_stage3_test.dart into GIFs.

    cd app
    VESPER_EVIDENCE_DIR=../docs/evidence/phase4-stage3 flutter test test/evidence/phase4_stage3_test.dart
    python ../docs/evidence/phase4-stage3/make_gifs.py

Needs Pillow. The `frames/` folder is deleted afterwards: only the GIFs and the stills are kept.

Frames are rendered 40 ms apart and played at 40 ms per frame (25 fps), so the GIF runs at the
speed of the app. One shared palette and a fixed Bayer dither keep the dark surfaces free of
banding and shimmer, as in docs/evidence/phase4-stage1/make_gifs.py.
"""

from __future__ import annotations

import shutil
from pathlib import Path

from PIL import Image, ImageChops

HERE = Path(__file__).parent
FRAMES = HERE / "frames"

# (frames folder, output name, milliseconds per frame)
JOBS = [
    ("fly", "astral-search-fly-to-1280x720.gif", 40),
    ("bottle", "serendipity-bottle-1280x720.gif", 100),
]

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
        print(f"no frames in {FRAMES / folder}, skipped {name}")
        return
    images = [Image.open(p).convert("RGB") for p in paths]
    grain = pattern(images[0].size)
    dithered = [ImageChops.add(im, grain, scale=1.0, offset=-128) for im in images]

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


if __name__ == "__main__":
    main()
