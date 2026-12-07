#!/usr/bin/env python3
"""Draw placeholder hazard sprites for The Other Lives.
Spike plate (marked floor tile), spikes, cracked stalactite,
lever switch, barred portcullis. Hard-edged pixel art, no smoothing,
same approach as the other make_*_sprites.py generators.
"""
from PIL import Image, ImageDraw
import os

OUT = os.path.join(os.path.dirname(__file__), "sprites", "hazards")
os.makedirs(OUT, exist_ok=True)

DARK = (20, 20, 28, 255)
STONE = (96, 96, 112, 255)
DSTONE = (64, 64, 78, 255)
LSTONE = (140, 140, 158, 255)
RUST = (150, 90, 52, 255)
DRUST = (110, 60, 36, 255)
RED = (217, 77, 77, 255)
DRED = (158, 40, 40, 255)
IRON = (70, 74, 88, 255)
DIRON = (44, 46, 58, 255)
LIRON = (120, 126, 146, 255)
GOLD = (242, 194, 48, 255)
DGOLD = (180, 140, 30, 255)
GREY = (200, 208, 216, 255)
DGREY = (120, 128, 140, 255)
WHITE = (255, 255, 255, 255)
BROWN = (122, 74, 33, 255)
ROCK = (104, 92, 88, 255)
DROCK = (70, 60, 58, 255)
LROCK = (150, 136, 128, 255)


def new(w, h):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def rect(d, x0, y0, x1, y1, color):
    d.rectangle([x0, y0, x1, y1], fill=color)


# ---- Spike plate: 32x16. A floor plate that is clearly MARKED so the
# trap is fair: rusty/discoloured stone, darker border, rivets, and a
# thin red warning stripe down the middle. Slightly raised (top edge
# highlight) so it reads as a plate, not plain floor.
img, d = new(32, 16)
rect(d, 0, 0, 31, 15, DSTONE)          # dark border / shadow edge
rect(d, 1, 1, 30, 14, STONE)           # plate face
rect(d, 1, 1, 30, 2, LSTONE)           # raised top highlight
rect(d, 2, 4, 29, 5, RUST)             # rusty discolour band
rect(d, 2, 11, 29, 12, DRUST)          # rusty band, lower
rect(d, 15, 6, 16, 10, RED)            # red warning stripe (centre)
rect(d, 15, 6, 16, 6, (255, 140, 130, 255))
rect(d, 3, 7, 4, 8, DGREY)             # rivets
rect(d, 27, 7, 28, 8, DGREY)
img.save(os.path.join(OUT, "spike_plate.png"))

# ---- Spikes: 32x32. Four steel spikes on a base bar. Point up.
img, d = new(32, 32)
rect(d, 0, 26, 31, 31, DIRON)          # base bar
rect(d, 0, 26, 31, 27, IRON)
for i, x0 in enumerate([1, 9, 17, 25]):
    # triangle: wide base at y=26, point at y=2
    d.polygon([(x0, 26), (x0 + 6, 26), (x0 + 3, 2)], fill=DGREY)
    d.polygon([(x0 + 1, 26), (x0 + 5, 26), (x0 + 3, 2)], fill=GREY)
    d.polygon([(x0 + 2, 20), (x0 + 3, 2), (x0 + 3, 20)], fill=WHITE)
img.save(os.path.join(OUT, "spikes.png"))

# ---- Stalactite: 32x48. Rock spike hanging from the ceiling, wide at
# the top, tapering to a point. Dark crack lines so the player can see
# it is cracked and about to fall.
img, d = new(32, 48)
d.polygon([(3, 0), (28, 0), (24, 12), (19, 26), (16, 47), (13, 26), (8, 12)],
          fill=DROCK)
d.polygon([(5, 0), (26, 0), (22, 12), (18, 26), (16, 44), (14, 26), (10, 12)],
          fill=ROCK)
d.polygon([(6, 0), (12, 0), (11, 12), (14, 26), (15, 40)], fill=LROCK)
# cracks: dark zig-zag lines
d.line([(18, 4), (15, 12), (19, 18), (15, 24)], fill=DARK, width=1)
d.line([(24, 8), (21, 14), (23, 20)], fill=DARK, width=1)
d.line([(10, 6), (12, 12), (10, 18)], fill=DARK, width=1)
# pale tip (mineral drip)
rect(d, 15, 44, 17, 47, (220, 220, 210, 255))
img.save(os.path.join(OUT, "stalactite.png"))

# ---- Switch: 32x32. A stone post with a lever. Lever arm angles up
# to the right, gold handle, red knob - readable as "hit this".
img, d = new(32, 32)
rect(d, 8, 24, 23, 31, DSTONE)         # stone base / post foot
rect(d, 10, 20, 21, 24, STONE)         # post
rect(d, 10, 20, 21, 21, LSTONE)
rect(d, 13, 14, 18, 19, DGOLD)         # pivot housing
d.polygon([(15, 15), (17, 15), (26, 4), (24, 2)], fill=DGOLD)  # lever arm
d.polygon([(15, 14), (17, 14), (25, 3), (23, 3)], fill=GOLD)
rect(d, 23, 0, 28, 5, RED)             # knob at the end of the lever
rect(d, 23, 0, 28, 1, (255, 140, 130, 255))
rect(d, 15, 16, 16, 17, DARK)          # pivot bolt
img.save(os.path.join(OUT, "switch.png"))

# ---- Portcullis: 64x96. Barred iron gate: frame, 4 vertical bars
# with pointed tips, 2 horizontal crossbars, gold rivets.
img, d = new(64, 96)
rect(d, 0, 0, 63, 95, DIRON)           # outer frame
rect(d, 2, 2, 61, 93, (0, 0, 0, 0))    # hollow middle (see-through)
rect(d, 0, 0, 63, 5, IRON)             # top bar
rect(d, 0, 90, 63, 95, IRON)           # bottom bar
for x0 in [8, 22, 36, 50]:
    rect(d, x0, 6, x0 + 5, 88, IRON)   # vertical bars
    rect(d, x0 + 1, 6, x0 + 2, 88, LIRON)
    d.polygon([(x0, 89), (x0 + 5, 89), (x0 + 2, 95)], fill=IRON)  # point
rect(d, 0, 30, 63, 35, IRON)           # crossbars
rect(d, 0, 60, 63, 65, IRON)
rect(d, 0, 30, 63, 31, LIRON)
rect(d, 0, 60, 63, 61, LIRON)
for x0 in [8, 22, 36, 50]:
    rect(d, x0 + 1, 31, x0 + 3, 33, GOLD)  # rivets on crossbars
    rect(d, x0 + 1, 61, x0 + 3, 63, GOLD)
img.save(os.path.join(OUT, "portcullis.png"))

print("hazard sprites written to", OUT)
for f in sorted(os.listdir(OUT)):
    print(" ", f)
