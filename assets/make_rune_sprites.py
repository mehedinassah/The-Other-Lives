#!/usr/bin/env python3
"""Draw the rune puzzle placeholder sprites for The Other Lives.

Four distinct angular pixel runes, pale blue-violet, 32x32 each, plus a
64x128 stone door. Hard-edged rectangles / polygons only, no smoothing,
so they stay crisp pixel art when Godot scales them with nearest filter.

Rune file names are 1-based (rune_1.png .. rune_4.png); the puzzle code
uses 0-based rune indices, so rune index i uses rune_{i+1}.png.
  index 0 -> rune_1.png : crossed diagonals (X with a notch)
  index 1 -> rune_2.png : triangle pierced by a vertical line
  index 2 -> rune_3.png : angular zigzag (lightning / Z)
  index 3 -> rune_4.png : diamond with a horizontal bar
"""
from PIL import Image, ImageDraw
import os

OUT = os.path.join(os.path.dirname(__file__), "sprites", "puzzles")
os.makedirs(OUT, exist_ok=True)

# Pale blue-violet rune palette (matches the checkpoint portal).
DARK = (74, 78, 150, 255)      # outline
BASE = (150, 160, 255, 255)    # main fill
BRIGHT = (205, 212, 255, 255)  # highlight / core
GLOW = (120, 130, 230, 90)     # faint halo

STONE_D = (38, 40, 56, 255)
STONE = (74, 78, 96, 255)
STONE_L = (110, 114, 134, 255)
STONE_HL = (150, 154, 172, 255)
GOLD = (242, 194, 48, 255)


def new(w, h):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def rect(d, x0, y0, x1, y1, color):
    # inclusive rect
    d.rectangle([x0, y0, x1, y1], fill=color)


def line(d, points, width, color):
    d.line(points, fill=color, width=width, joint="curve")


def rune_base(d):
    # Faint halo so the rune reads as glowing on a dark wall.
    d.ellipse([2, 2, 29, 29], fill=GLOW)


def save(img, name):
    path = os.path.join(OUT, name)
    img.save(path)
    print("wrote", path)


# ---- Rune 1 (index 0): crossed diagonals, X with a notch ----
img, d = new(32, 32)
rune_base(d)
line(d, [(7, 7), (25, 25)], 4, DARK)
line(d, [(25, 7), (7, 25)], 4, DARK)
line(d, [(8, 8), (24, 24)], 2, BASE)
line(d, [(24, 8), (8, 24)], 2, BASE)
rect(d, 15, 4, 16, 7, BRIGHT)   # notch at the top
rect(d, 15, 15, 16, 16, BRIGHT)  # bright core
save(img, "rune_1.png")

# ---- Rune 2 (index 1): triangle pierced by a vertical line ----
img, d = new(32, 32)
rune_base(d)
d.polygon([(16, 5), (27, 25), (5, 25)], outline=DARK, fill=BASE)
d.polygon([(16, 9), (23, 23), (9, 23)], outline=BASE, fill=BASE)
line(d, [(16, 2), (16, 29)], 4, DARK)
line(d, [(16, 3), (16, 28)], 2, BRIGHT)
rect(d, 15, 13, 16, 18, BRIGHT)  # bright core where the line crosses
save(img, "rune_2.png")

# ---- Rune 3 (index 2): angular zigzag (lightning / Z) ----
img, d = new(32, 32)
rune_base(d)
pts = [(8, 5), (24, 5), (12, 15), (24, 15), (8, 27), (22, 27)]
line(d, pts, 5, DARK)
line(d, pts, 3, BASE)
rect(d, 8, 5, 10, 7, BRIGHT)
rect(d, 12, 14, 14, 16, BRIGHT)
save(img, "rune_3.png")

# ---- Rune 4 (index 3): diamond with a horizontal bar ----
img, d = new(32, 32)
rune_base(d)
d.polygon([(16, 4), (27, 16), (16, 28), (5, 16)], outline=DARK, fill=BASE)
d.polygon([(16, 8), (23, 16), (16, 24), (9, 16)], outline=BASE, fill=BASE)
line(d, [(3, 16), (29, 16)], 4, DARK)
line(d, [(4, 16), (28, 16)], 2, BRIGHT)
rect(d, 15, 15, 16, 16, BRIGHT)  # bright core
save(img, "rune_4.png")

# ---- Stone door: 64x128, two slab panels in a frame ----
img, d = new(64, 128)
# frame
rect(d, 0, 0, 63, 127, STONE_D)
rect(d, 2, 2, 61, 125, STONE_L)
rect(d, 2, 2, 61, 5, STONE_HL)   # lintel highlight
rect(d, 6, 6, 57, 121, STONE)
# centre seam (glows pale blue-violet)
rect(d, 30, 6, 33, 121, STONE_D)
rect(d, 31, 6, 32, 121, BASE)
# left panel
rect(d, 10, 10, 28, 58, STONE_L)
rect(d, 10, 10, 28, 12, STONE_HL)
rect(d, 10, 66, 28, 114, STONE_L)
rect(d, 10, 66, 28, 68, STONE_HL)
# right panel
rect(d, 36, 10, 54, 58, STONE_L)
rect(d, 36, 10, 54, 12, STONE_HL)
rect(d, 36, 66, 54, 114, STONE_L)
rect(d, 36, 66, 54, 68, STONE_HL)
# studs
for sx in (12, 26, 38, 52):
    for sy in (16, 52, 72, 108):
        rect(d, sx, sy, sx + 1, sy + 1, GOLD)
# small rune marks near the top of each panel
rect(d, 17, 22, 20, 25, BASE)
rect(d, 43, 22, 46, 25, BASE)
save(img, "rune_door.png")
