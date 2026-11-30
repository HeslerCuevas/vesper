"""Turns the PNG frames written by app/test/evidence/phase3_test.dart into GIFs.

    cd app
    VESPER_EVIDENCE_DIR=../docs/evidence/phase3 flutter test test/evidence/phase3_test.dart
    python ../docs/evidence/phase3/make_gifs.py

Needs Pillow. The `frames/` folder is deleted afterwards: only the GIFs and stills are kept.
"""

from __future__ import annotations

import shutil
from pathlib import Path

from PIL import Image

HERE = Path(__file__).parent
FRAMES = HERE / "frames"

# (frames folder, output name, milliseconds per frame)
JOBS = [
    ("ember", "ember-breathing-1280x720.gif", 250),
    ("ash-full", "ash-dissolve-1280x720.gif", 50),
    ("ash-reduced", "ash-dissolve-reduced-motion-1280x720.gif", 50),
]


def build(folder: str, name: str, duration: int) -> None:
    paths = sorted((FRAMES / folder).glob("*.png"))
    if not paths:
        raise SystemExit(f"no frames in {FRAMES / folder}")
    # One shared palette keeps the flat colors from shimmering between frames.
    images = [Image.open(p).convert("RGB") for p in paths]
    palette = images[len(images) // 2].quantize(colors=128, method=Image.Quantize.MEDIANCUT)
    frames = [im.quantize(palette=palette, dither=Image.Dither.NONE) for im in images]
    frames[0].save(
        HERE / name,
        save_all=True,
        append_images=frames[1:],
        duration=duration,
        loop=0,
        optimize=True,
        disposal=1,
    )
    size = (HERE / name).stat().st_size / 1024
    print(f"{name}: {len(frames)} frames, {images[0].size[0]}x{images[0].size[1]}, {size:.0f} KB")


def main() -> None:
    for job in JOBS:
        build(*job)
    shutil.rmtree(FRAMES)


if __name__ == "__main__":
    main()
