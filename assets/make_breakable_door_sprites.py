#!/usr/bin/env python3
"""Draw the breakable-door sprites for The Other Lives (Phase 2, 2026-12-09).

boarded_door.png: 64x192 boarded-up wooden door. Five horizontal planks
nailed across a dark doorway, a diagonal brace, jagged cracks and a
broken plank end, so it reads instantly as weak / smashable — distinct
from the solid rune door, the portcullis and the cracked stone walls.
The bottom 64px band (y 128-192) is a self-contained 2-plank barricade:
the low CollapsedStair variant uses it as a region_rect.

Hard-edged rectangles only, no smoothing, so it stays crisp pixel art
when Godot scales it with nearest filter. Palette follows the Church
Pack wood browns used by make_plank_sprites.py.
"""
from PIL import Image, ImageDraw
import os

OUT = os.path.join(os.path.dirname(__file__), "sprites", "hazards")
os.makedirs(OUT, exist_ok=True)

DARK = (12, 10, 18, 255)        # the doorway darkness behind the planks
WOOD = (146, 102, 52, 255)
WOOD_LIGHT = (178, 132, 74, 255)
WOOD_DARK = (104, 70, 34, 255)
BRACE = (120, 84, 44, 255)      # diagonal brace, darker than the planks
BRACE_DARK = (84, 58, 28, 255)
POST = (74, 52, 28, 255)        # door frame posts
POST_LIGHT = (104, 70, 34, 255)
GRAIN = (120, 82, 40, 255)
NAIL = (40, 40, 48, 255)
CRACK = (28, 18, 10, 255)
EDGE = (58, 38, 18, 255)


def new(w, h):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def rect(d, x0, y0, x1, y1, color):
    # inclusive rect
    d.rectangle([x0, y0, x1, y1], fill=color)


def draw_plank(d, x0, y0, x1, y1, cracked=False, broken_end=False):
    # base + outline
    rect(d, x0, y0, x1, y1, EDGE)
    rect(d, x0 + 1, y0 + 1, x1 - 1, y1 - 1, WOOD)
    # sunlit top edge
    rect(d, x0 + 1, y0 + 1, x1 - 1, y0 + 2, WOOD_LIGHT)
    # bottom shadow
    rect(d, x0 + 1, y1 - 2, x1 - 1, y1 - 1, WOOD_DARK)
    # wood grain
    mid = (y0 + y1) // 2
    rect(d, x0 + 6, mid, x0 + 22, mid, GRAIN)
    rect(d, x0 + 30, mid + 2, x1 - 8, mid + 2, GRAIN)
    rect(d, x0 + 12, mid - 3, x0 + 18, mid - 3, GRAIN)
    # nails near both ends
    rect(d, x0 + 3, mid - 1, x0 + 4, mid, NAIL)
    rect(d, x1 - 4, mid - 1, x1 - 3, mid, NAIL)
    if broken_end:
        # right end snapped off: dark hole where the board is missing
        rect(d, x1 - 9, y0, x1, y1, DARK)
    if cracked:
        # jagged crack running down across the plank
        cx = (x0 + x1) // 2 - 6
        crack = [(cx, y0 + 1), (cx + 1, y0 + 3), (cx - 1, y0 + 5),
                 (cx, y0 + 7), (cx - 2, y0 + 9), (cx - 1, y0 + 11),
                 (cx - 3, y0 + 13), (cx - 2, y0 + 15), (cx - 4, y0 + 17)]
        for x, y in crack:
            if y0 <= y <= y1:
                rect(d, x, y, x, y, CRACK)
        # split line along the grain
        rect(d, cx - 2, mid + 4, cx + 10, mid + 4, CRACK)


def draw_door():
    W, H = 64, 192
    img, d = new(W, H)
    # dark doorway behind everything
    rect(d, 0, 0, W - 1, H - 1, DARK)
    # frame posts (left/right edges)
    rect(d, 0, 0, 3, H - 1, POST)
    rect(d, 60, 0, 63, H - 1, POST)
    rect(d, 3, 0, 3, H - 1, POST_LIGHT)
    rect(d, 60, 0, 60, H - 1, POST_LIGHT)
    # five horizontal planks + one short broken plank at the bottom
    planks = [
        (4, 6, 59, 33, False, False),
        (4, 39, 59, 66, True, False),
        (4, 72, 59, 99, False, True),   # broken right end
        (4, 105, 59, 132, True, False),
        (4, 138, 59, 165, False, False),
        (4, 171, 59, 188, True, False),  # short bottom plank
    ]
    for x0, y0, x1, y1, cracked, broken in planks:
        draw_plank(d, x0, y0, x1, y1, cracked=cracked, broken_end=broken)
    # diagonal brace, top-left to bottom-right, over the planks
    # (drawn as a thick stepped diagonal so it stays pixel-crisp)
    for i in range(0, 176, 4):
        x = 6 + i * 52 // 176
        y = 10 + i
        rect(d, x, y, x + 9, y + 3, BRACE)
        rect(d, x, y + 3, x + 9, y + 3, BRACE_DARK)
    # brace nails
    rect(d, 10, 14, 11, 15, NAIL)
    rect(d, 50, 176, 51, 177, NAIL)
    # big jagged crack down the middle plank, through the brace
    crack = [(30, 72), (31, 76), (29, 80), (30, 84), (28, 88),
             (29, 92), (27, 96), (28, 99)]
    for x, y in crack:
        rect(d, x, y, x, y, CRACK)
    img.save(os.path.join(OUT, "boarded_door.png"))
    print("wrote boarded_door.png (64x192)")


if __name__ == "__main__":
    draw_door()
