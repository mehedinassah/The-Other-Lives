#!/usr/bin/env python3
"""Draw the health-upgrade pickup sprite for The Other Lives.

A golden heart-vessel: a crimson pixel heart inside a gold ring,
with sparkles. 32x32, hard-edged pixel art, no smoothing,
same approach as the other make_*_sprites.py generators.
"""
from PIL import Image, ImageDraw
import os

OUT = os.path.join(os.path.dirname(__file__), "sprites", "pickups")
os.makedirs(OUT, exist_ok=True)

GOLD = (242, 194, 48, 255)
DGOLD = (180, 140, 30, 255)
LGOLD = (255, 224, 130, 255)
RED = (217, 77, 77, 255)
DRED = (158, 40, 40, 255)
PINK = (255, 150, 150, 255)
WHITE = (255, 255, 255, 255)


def new(w, h):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def heart():
    """Crimson heart (12x10) inside a gold ring, on 32x32."""
    img, d = new(32, 32)
    # Gold ring: circle radius 13-14 around centre (16, 16).
    cx, cy = 16, 16
    for y in range(32):
        for x in range(32):
            dist = ((x - cx + 0.5) ** 2 + (y - cy + 0.5) ** 2) ** 0.5
            if 12.5 <= dist <= 14.0:
                # Darker gold on the lower half, bright on the upper.
                d.point((x, y), fill=DGOLD if y > cy else GOLD)
            elif 11.5 <= dist < 12.5 and y <= cy:
                d.point((x, y), fill=LGOLD)
    # Heart bitmap, 6 wide x 5 tall, scaled 2x -> 12x10, centred (16, 17).
    rows = [
        "XX.XX.",
        "XXXXXX",
        "XXXXXX",
        ".XXXX.",
        "..XX..",
    ]
    ox, oy = 10, 12
    for ry, row in enumerate(rows):
        for rx, ch in enumerate(row):
            if ch != "X":
                continue
            for dy in range(2):
                for dx in range(2):
                    px, py = ox + rx * 2 + dx, oy + ry * 2 + dy
                    # Highlight on the upper-left lobe, dark edge at bottom.
                    if ry == 0 and rx <= 1:
                        col = PINK
                    elif ry >= 3:
                        col = DRED
                    else:
                        col = RED
                    d.point((px, py), fill=col)
    # Sparkles: white/gold pixels at the ring's diagonals.
    for (x, y, col) in [(3, 5, WHITE), (28, 6, LGOLD), (4, 27, LGOLD), (27, 27, WHITE)]:
        d.point((x, y), fill=col)
    img.save(os.path.join(OUT, "health_heart.png"))
    print("wrote health_heart.png")


if __name__ == "__main__":
    heart()
