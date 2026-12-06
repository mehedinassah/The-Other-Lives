#!/usr/bin/env python3
"""Draw the first pixel-art sprites for The Other Lives.
Player: blue knight, 32x48. Enemy: red horned creature, 32x48.
Sword: horizontal blade, 40x16. Shield: kite shield, 24x32.
All drawn with hard-edged rectangles / polygons, no smoothing,
so they stay crisp pixel art when Godot scales them with nearest filter.
"""
from PIL import Image, ImageDraw
import os

OUT = os.path.join(os.path.dirname(__file__), "sprites")
os.makedirs(OUT, exist_ok=True)

DARK = (26, 26, 46, 255)
BLUE = (89, 166, 242, 255)
DBLUE = (42, 90, 158, 255)
LBLUE = (120, 190, 255, 255)
SKIN = (232, 184, 138, 255)
GOLD = (242, 194, 48, 255)
GREY = (200, 208, 216, 255)
DGREY = (120, 128, 140, 255)
BROWN = (122, 74, 33, 255)
BLACK = (20, 20, 28, 255)
WHITE = (255, 255, 255, 255)
RED = (217, 77, 77, 255)
DRED = (158, 40, 40, 255)
LRED = (240, 120, 110, 255)

def new(w, h):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)

def rect(d, x0, y0, x1, y1, color):
    # inclusive rect
    d.rectangle([x0, y0, x1, y1], fill=color)

# ---- Player: blue knight, 32x48 ----
img, d = new(32, 48)
# plume (gold, on top of helmet)
rect(d, 14, 0, 17, 4, GOLD)
rect(d, 13, 1, 18, 3, GOLD)
# helmet: dark outline, then blue
rect(d, 7, 3, 25, 15, DARK)
rect(d, 8, 4, 24, 14, BLUE)
rect(d, 8, 4, 24, 7, LBLUE)  # highlight
rect(d, 7, 12, 25, 14, DBLUE)  # brim
# face
rect(d, 10, 15, 22, 20, SKIN)
rect(d, 10, 15, 22, 16, DARK)  # shadow under helmet
# eye (facing right)
rect(d, 19, 17, 20, 18, BLACK)
rect(d, 10, 19, 12, 19, (180, 120, 80, 255))  # mouth hint
# neck / collar
rect(d, 13, 20, 18, 22, DARK)
# torso: outline then blue tunic
rect(d, 6, 22, 26, 36, DARK)
rect(d, 7, 23, 25, 35, BLUE)
rect(d, 7, 23, 25, 25, LBLUE)
# chest emblem (gold diamond)
rect(d, 15, 26, 17, 28, GOLD)
rect(d, 16, 25, 16, 29, GOLD)
# belt
rect(d, 7, 31, 25, 33, BROWN)
rect(d, 14, 31, 18, 33, GOLD)
# shoulder pads (grey)
rect(d, 5, 22, 9, 26, DGREY)
rect(d, 5, 22, 9, 23, GREY)
rect(d, 23, 22, 27, 26, DGREY)
rect(d, 23, 22, 27, 23, GREY)
# left arm (back arm)
rect(d, 5, 26, 8, 34, DBLUE)
rect(d, 5, 34, 8, 36, SKIN)
# right arm (sword arm, forward)
rect(d, 24, 26, 27, 32, DBLUE)
rect(d, 24, 32, 27, 34, SKIN)
# legs: two separate legs with a gap, dark blue
rect(d, 9, 36, 14, 44, DBLUE)
rect(d, 18, 36, 23, 44, DBLUE)
rect(d, 9, 36, 14, 37, DARK)
rect(d, 18, 36, 23, 37, DARK)
# boots
rect(d, 8, 44, 15, 47, BLACK)
rect(d, 17, 44, 24, 47, BLACK)
img.save(os.path.join(OUT, "player.png"))

# ---- Enemy: red horned creature, 32x48 ----
img, d = new(32, 48)
# horns
rect(d, 6, 0, 9, 6, GREY)
rect(d, 5, 1, 8, 4, DGREY)
rect(d, 22, 0, 25, 6, GREY)
rect(d, 23, 1, 26, 4, DGREY)
# head: outline then red
rect(d, 7, 4, 25, 16, DARK)
rect(d, 8, 5, 24, 15, RED)
rect(d, 8, 5, 24, 7, LRED)
# angry eyes: white with black pupils
rect(d, 10, 9, 13, 11, WHITE)
rect(d, 12, 9, 13, 11, BLACK)
rect(d, 19, 9, 22, 11, WHITE)
rect(d, 19, 9, 20, 11, BLACK)
# angry brows
rect(d, 10, 8, 13, 8, DARK)
rect(d, 19, 8, 22, 8, DARK)
# mouth: dark with teeth
rect(d, 12, 13, 20, 15, DARK)
rect(d, 13, 13, 14, 14, WHITE)
rect(d, 17, 13, 18, 14, WHITE)
# body: outline then red, lighter belly
rect(d, 6, 16, 26, 36, DARK)
rect(d, 7, 17, 25, 35, RED)
rect(d, 10, 20, 22, 32, LRED)
rect(d, 10, 20, 22, 22, (255, 160, 150, 255))
# shoulder spikes
rect(d, 5, 16, 8, 19, GREY)
rect(d, 24, 16, 27, 19, GREY)
# arms
rect(d, 3, 18, 6, 30, DRED)
rect(d, 3, 30, 6, 32, GREY)  # claws
rect(d, 26, 18, 29, 30, DRED)
rect(d, 26, 30, 29, 32, GREY)
# legs
rect(d, 9, 36, 14, 44, DRED)
rect(d, 18, 36, 23, 44, DRED)
# feet
rect(d, 8, 44, 15, 47, BLACK)
rect(d, 17, 44, 24, 47, BLACK)
img.save(os.path.join(OUT, "enemy.png"))

# ---- Sword: horizontal, pointing right, 40x16 ----
img, d = new(40, 16)
# handle
rect(d, 0, 6, 6, 9, BROWN)
rect(d, 0, 6, 2, 9, DARK)  # pommel
# guard (gold, vertical)
rect(d, 7, 3, 9, 12, GOLD)
rect(d, 7, 3, 9, 4, (255, 220, 120, 255))
# blade: light grey, white top edge, pointed tip
rect(d, 10, 6, 36, 9, GREY)
rect(d, 10, 6, 36, 7, WHITE)
rect(d, 37, 7, 39, 8, GREY)
img.save(os.path.join(OUT, "sword.png"))

# ---- Shield: kite shield, 24x32 ----
img, d = new(24, 32)
# outline polygon, then inner blue, gold trim, centre boss
d.polygon([(1, 0), (23, 0), (23, 14), (12, 31), (1, 14)], fill=DARK)
d.polygon([(3, 2), (21, 2), (21, 13), (12, 28), (3, 13)], fill=BLUE)
d.polygon([(5, 4), (19, 4), (19, 12), (12, 25), (5, 12)], fill=DBLUE)
# centre boss (gold diamond)
d.polygon([(12, 8), (16, 13), (12, 18), (8, 13)], fill=GOLD)
d.polygon([(12, 11), (14, 13), (12, 15), (10, 13)], fill=(255, 220, 120, 255))
img.save(os.path.join(OUT, "shield.png"))

print("sprites written to", OUT)
for f in sorted(os.listdir(OUT)):
    print(" ", f)
