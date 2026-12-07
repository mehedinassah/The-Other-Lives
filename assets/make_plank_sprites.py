#!/usr/bin/env python3
"""Draw the collapsing-bridge plank sprites for The Other Lives.
plank.png: wooden plank, 48x12. plank_cracked.png: same plank with
dark jagged cracks across it (shown during the 0.3s warning).
Hard-edged rectangles only, no smoothing, so they stay crisp pixel
art when Godot scales them with nearest filter.
"""
from PIL import Image, ImageDraw
import os

OUT = os.path.join(os.path.dirname(__file__), "sprites", "hazards")
os.makedirs(OUT, exist_ok=True)

WOOD = (146, 102, 52, 255)
WOOD_LIGHT = (178, 132, 74, 255)
WOOD_DARK = (104, 70, 34, 255)
EDGE = (58, 38, 18, 255)
GRAIN = (120, 82, 40, 255)
NAIL = (40, 40, 48, 255)
CRACK = (28, 18, 10, 255)


def new(w, h):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def rect(d, x0, y0, x1, y1, color):
    # inclusive rect
    d.rectangle([x0, y0, x1, y1], fill=color)


def draw_plank(d, cracked):
    # base + outline
    rect(d, 0, 0, 47, 11, EDGE)
    rect(d, 1, 1, 46, 10, WOOD)
    # sunlit top edge
    rect(d, 1, 1, 46, 2, WOOD_LIGHT)
    # bottom shadow
    rect(d, 1, 9, 46, 10, WOOD_DARK)
    # wood grain
    rect(d, 4, 4, 20, 4, GRAIN)
    rect(d, 26, 6, 42, 6, GRAIN)
    rect(d, 12, 7, 18, 7, GRAIN)
    rect(d, 32, 4, 36, 4, GRAIN)
    # nails near both ends
    rect(d, 4, 5, 5, 6, NAIL)
    rect(d, 42, 5, 43, 6, NAIL)
    if cracked:
        # jagged crack running down across the plank, left of centre
        crack = [(16, 1), (17, 2), (15, 3), (16, 4), (14, 5), (15, 6),
                 (13, 7), (14, 8), (12, 9), (13, 10)]
        for x, y in crack:
            rect(d, x, y, x, y, CRACK)
        # second shorter crack near the right end
        crack2 = [(34, 1), (33, 2), (34, 3), (32, 4), (33, 5), (31, 6)]
        for x, y in crack2:
            rect(d, x, y, x, y, CRACK)
        # split line along the grain between the cracks
        rect(d, 17, 5, 30, 5, CRACK)


img, d = new(48, 12)
draw_plank(d, False)
img.save(os.path.join(OUT, "plank.png"))

img, d = new(48, 12)
draw_plank(d, True)
img.save(os.path.join(OUT, "plank_cracked.png"))

print("wrote plank.png and plank_cracked.png to", OUT)
