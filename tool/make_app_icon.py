"""Draws the Vesper brand icon: a terracotta wax seal with a white quill, 1024x1024.

Writes two files into app/assets/icon/:
  vesper_icon.png             the full icon on the #0F0D0C canvas (web, iOS, legacy Android)
  vesper_icon_foreground.png  the seal alone on transparency, inside the adaptive-icon safe zone

Run from the repo root:  python tool/make_app_icon.py
Needs Pillow. The art is original (drawn here from curves), so it carries no third-party license.
"""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw

SIZE = 1024
SCALE = 4  # draw at 4096 and shrink, for clean edges
CANVAS = (0x0F, 0x0D, 0x0C, 255)  # the adaptive background, #0F0D0C
SEAL = (0xC4, 0x5D, 0x4D, 255)  # the one accent, wax-seal terracotta
SEAL_DEEP = (0xA9, 0x4B, 0x3B, 255)
QUILL = (0xFF, 0xFF, 0xFF, 255)

OUT = Path(__file__).resolve().parent.parent / "app" / "assets" / "icon"


def bezier(p0, p1, p2, p3, steps=80):
    pts = []
    for i in range(steps + 1):
        t = i / steps
        u = 1 - t
        x = u**3 * p0[0] + 3 * u * u * t * p1[0] + 3 * u * t * t * p2[0] + t**3 * p3[0]
        y = u**3 * p0[1] + 3 * u * u * t * p1[1] + 3 * u * t * t * p2[1] + t**3 * p3[1]
        pts.append((x, y))
    return pts


def draw_seal(draw: ImageDraw.ImageDraw, cx: float, cy: float, diameter: float, scale: int) -> None:
    r = diameter / 2 * scale
    cx *= scale
    cy *= scale

    def at(u: float, v: float) -> tuple[float, float]:
        """A point in the seal's own space: (0, 0) top left of the seal, (1, 1) bottom right."""
        # The quill is drawn at 88% around the centre so it clears the ring.
        u = 0.5 + (u - 0.5) * 0.88
        v = 0.5 + (v - 0.5) * 0.88
        return (cx - r + u * 2 * r, cy - r + v * 2 * r)

    # The seal: a disc with a slightly deeper ring just inside its edge.
    draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=SEAL)
    ring = r * 0.90
    draw.ellipse(
        (cx - ring, cy - ring, cx + ring, cy + ring),
        outline=SEAL_DEEP,
        width=max(2, int(r * 0.022)),
    )

    # The quill: a long narrow vane that sweeps to a tip at the upper right, a bare shaft
    # below it, and a cut nib. Slits along both edges keep it a feather, not a leaf.
    tip = (0.77, 0.15)
    join = (0.37, 0.64)  # where the vane meets the bare shaft
    nib = (0.235, 0.875)
    upper = bezier(join, (0.30, 0.40), (0.52, 0.15), tip)  # join -> tip, upper left edge
    lower = bezier(tip, (0.80, 0.36), (0.60, 0.58), join)  # tip -> join, lower right edge
    draw.polygon([at(*p) for p in upper + lower[1:]], fill=QUILL)

    # The shaft, with a diagonal cut at the nib.
    shaft_w = max(2, int(r * 0.050))
    draw.line([at(*join), at(*nib)], fill=QUILL, width=shaft_w)
    draw.polygon(
        [at(0.215, 0.855), at(0.262, 0.835), at(0.248, 0.905), at(0.215, 0.905)],
        fill=QUILL,
    )

    # The spine, cut into the vane in the seal color.
    draw.line([at(*join), at(0.74, 0.19)], fill=SEAL, width=max(2, int(r * 0.016)))

    # Slits that run in from the edges toward the spine, slanting back toward the shaft.
    def slit(edge_pt, spine_pt, depth=0.55):
        ex, ey = edge_pt
        sx, sy = spine_pt
        back = (join[0] - tip[0], join[1] - tip[1])
        target = (sx + 0.05 * back[0], sy + 0.05 * back[1])
        end = (ex + (target[0] - ex) * depth, ey + (target[1] - ey) * depth)
        draw.line([at(ex, ey), at(*end)], fill=SEAL, width=max(2, int(r * 0.016)))

    def on_spine(f):  # f = 0 at the join, 1 at the tip
        return (join[0] + (tip[0] - join[0]) * f, join[1] + (tip[1] - join[1]) * f)

    for i in (28, 46, 62):
        slit(upper[i], on_spine(i / 80))
    for i in (22, 40, 56):
        slit(lower[i], on_spine(1 - i / 80))

def render(background, diameter: float) -> Image.Image:
    big = SIZE * SCALE
    img = Image.new("RGBA", (big, big), background)
    draw = ImageDraw.Draw(img)
    draw_seal(draw, SIZE / 2, SIZE / 2, diameter, SCALE)
    return img.resize((SIZE, SIZE), Image.LANCZOS)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    # The full icon: the seal fills about three quarters of the canvas.
    render(CANVAS, 760).save(OUT / "vesper_icon.png", optimize=True)
    # Adaptive foreground: Android crops to a circle or squircle and keeps only the central
    # two thirds (about 676 px) safe, so the seal sits inside that on transparency.
    render((0, 0, 0, 0), 640).save(OUT / "vesper_icon_foreground.png", optimize=True)
    print("wrote", OUT / "vesper_icon.png", "and", OUT / "vesper_icon_foreground.png")


if __name__ == "__main__":
    main()
