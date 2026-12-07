#!/usr/bin/env python3
"""Draw placeholder hazard sprites for The Other Lives.
TNT barrel: red-brown wooden barrel with metal bands and a lit fuse, 32x48.
Cracked wall: grey-blue stone wall segment with a jagged crack pattern, 64x64.
Same hard-edged rectangle / polygon approach as make_sprites.py, so the
sprites stay crisp pixel art under Godot's nearest filter.
"""
from PIL import Image, ImageDraw
import os

OUT = os.path.join(os.path.dirname(__file__), "sprites", "hazards")
os.makedirs(OUT, exist_ok=True)

DARK = (26, 26, 46, 255)
BROWN = (146, 90, 40, 255)
DBROWN = (110, 65, 28, 255)
LBROWN = (178, 118, 58, 255)
BARK = (60, 35, 15, 255)
GREY = (130, 135, 148, 255)
DGREY = (88, 90, 102, 255)
LGREY = (170, 175, 188, 255)
RED = (200, 50, 40, 255)
DRED = (140, 30, 26, 255)
YELLOW = (255, 210, 60, 255)
ORANGE = (255, 140, 40, 255)
WHITE = (255, 255, 255, 255)
BLACK = (20, 20, 28, 255)
STONE = (96, 100, 120, 255)
LSTONE = (122, 126, 148, 255)
DSTONE = (72, 75, 94, 255)
MORTAR = (48, 50, 64, 255)
CRACK = (26, 26, 34, 255)


def new(w, h):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def rect(d, x0, y0, x1, y1, color):
    # inclusive rect
    d.rectangle([x0, y0, x1, y1], fill=color)


# ---- TNT barrel, 32x48 ----
img, d = new(32, 48)
# fuse: a short cord sticking out of the top, bent to the right
rect(d, 15, 2, 16, 9, DBROWN)
rect(d, 17, 2, 20, 3, DBROWN)
# fuse spark (bright, at the tip)
rect(d, 18, 0, 22, 2, YELLOW)
rect(d, 19, 0, 20, 1, WHITE)
rect(d, 17, 1, 17, 1, ORANGE)
rect(d, 23, 1, 23, 1, ORANGE)
# barrel top rim
rect(d, 8, 8, 23, 11, BARK)
rect(d, 9, 9, 22, 10, LBROWN)
# barrel body: dark outline, then wood planks
rect(d, 6, 8, 25, 47, BARK)
rect(d, 7, 9, 24, 46, BROWN)
# plank seams (vertical)
rect(d, 11, 9, 11, 46, DBROWN)
rect(d, 16, 9, 16, 46, DBROWN)
rect(d, 21, 9, 21, 46, DBROWN)
# light from the left
rect(d, 8, 9, 9, 46, LBROWN)
# metal bands (grey, with dark outline and a light top edge)
for y0 in (13, 26, 39):
    rect(d, 6, y0, 25, y0 + 3, DGREY)
    rect(d, 7, y0 + 1, 24, y0 + 2, GREY)
    rect(d, 7, y0 + 1, 24, y0 + 1, LGREY)
# red warning diamond in the middle
d.polygon([(16, 29), (20, 33), (16, 37), (12, 33)], fill=RED)
d.polygon([(16, 31), (18, 33), (16, 35), (14, 33)], fill=DRED)
img.save(os.path.join(OUT, "tnt_barrel.png"))

# ---- Cracked wall, 64x64 ----
img, d = new(64, 64)
# stone base
rect(d, 0, 0, 63, 63, STONE)
# brick courses: mortar lines, staggered vertical joints
for y0 in (21, 42):
    rect(d, 0, y0, 63, y0 + 1, MORTAR)
# vertical joints, staggered per row
for x0 in (21, 42):
    rect(d, x0, 0, x0 + 1, 20, MORTAR)
for x0 in (10, 32, 53):
    rect(d, x0, 22, x0 + 1, 41, MORTAR)
for x0 in (21, 42):
    rect(d, x0, 43, x0 + 1, 63, MORTAR)
# per-brick shading: light top edge, dark bottom edge
for y0, y1 in ((0, 21), (22, 42), (43, 63)):
    rect(d, 0, y0, 63, y0, LSTONE)
    rect(d, 0, y1 - 2, 63, y1 - 2, DSTONE)
# a few darker / lighter individual stones for variety
rect(d, 23, 2, 40, 19, DSTONE)
rect(d, 23, 2, 40, 3, LSTONE)
rect(d, 44, 24, 62, 40, (104, 108, 130, 255))
rect(d, 2, 44, 19, 61, DSTONE)
# main jagged crack: top-left down to bottom-right, width 2
d.line([(6, 0), (12, 9), (9, 18), (17, 27), (14, 36), (22, 45),
        (19, 54), (26, 63)], fill=CRACK, width=2)
# branch cracks
d.line([(12, 9), (20, 6), (28, 10)], fill=CRACK, width=2)
d.line([(17, 27), (26, 30), (33, 27)], fill=CRACK, width=2)
d.line([(22, 45), (30, 50), (38, 47)], fill=CRACK, width=2)
# small chips where the crack meets the edges
rect(d, 5, 0, 7, 2, CRACK)
rect(d, 25, 61, 27, 63, CRACK)
img.save(os.path.join(OUT, "cracked_wall.png"))

print("hazard sprites written to", OUT)
for f in sorted(os.listdir(OUT)):
    print(" ", f)
