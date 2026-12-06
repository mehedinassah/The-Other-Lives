#!/usr/bin/env python3
"""Stage 2 - Basic Swordsman sprite set (TEMPORARY PLACEHOLDER ART).
A human swordsman: grey helmet with red plume, dark grey tunic, red sash,
sheathed sword at his hip. Proper hand-drawn swordsman art can replace
these later with the same filenames.
Poses: idle, walk_a, walk_b, windup, strike, hurt, dead (48x24 lying).
"""
from PIL import Image, ImageDraw
import os

BASE = os.path.dirname(__file__)
SPR = os.path.join(BASE, "sprites")

DARK = (26, 26, 46, 255)
GREY = (200, 208, 216, 255)
DGREY = (90, 95, 110, 255)
DDGREY = (55, 58, 70, 255)
SKIN = (232, 184, 138, 255)
RED = (178, 40, 40, 255)
GOLD = (242, 194, 48, 255)
BROWN = (122, 74, 33, 255)
BLACK = (20, 20, 28, 255)
WHITE = (255, 255, 255, 255)

def rect(d, x0, y0, x1, y1, color):
    d.rectangle([x0, y0, x1, y1], fill=color)

def new(w, h):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)

def draw_swordsman():
    img, d = new(32, 48)
    # plume (red)
    rect(d, 14, 0, 17, 4, RED)
    # helmet: dark outline, grey
    rect(d, 7, 3, 25, 15, DARK)
    rect(d, 8, 4, 24, 14, GREY)
    rect(d, 8, 4, 24, 7, WHITE)
    rect(d, 7, 12, 25, 14, DGREY)
    # face
    rect(d, 10, 15, 22, 20, SKIN)
    rect(d, 10, 15, 22, 16, DARK)
    rect(d, 19, 17, 20, 18, BLACK)  # eye, facing right
    # neck
    rect(d, 13, 20, 18, 22, DARK)
    # torso: dark grey tunic
    rect(d, 6, 22, 26, 36, DARK)
    rect(d, 7, 23, 25, 35, DGREY)
    rect(d, 7, 23, 25, 25, GREY)
    # red sash
    rect(d, 7, 29, 25, 31, RED)
    # belt
    rect(d, 7, 32, 25, 34, BROWN)
    rect(d, 14, 32, 18, 34, GOLD)
    # shoulder pad
    rect(d, 5, 22, 9, 26, DGREY)
    rect(d, 23, 22, 27, 26, DGREY)
    # arms
    rect(d, 5, 26, 8, 34, DDGREY)
    rect(d, 5, 34, 8, 36, SKIN)
    rect(d, 24, 26, 27, 32, DDGREY)
    rect(d, 24, 32, 27, 34, SKIN)
    # sheathed sword at left hip (small, pointing down-left)
    rect(d, 4, 32, 6, 40, GREY)
    rect(d, 3, 31, 7, 32, GOLD)
    # legs
    rect(d, 9, 36, 14, 44, DDGREY)
    rect(d, 18, 36, 23, 44, DDGREY)
    # boots
    rect(d, 8, 44, 15, 47, BLACK)
    rect(d, 17, 44, 24, 47, BLACK)
    return img

def shear(img, amount):
    w, h = img.size
    data = (1, amount, -amount * h, 0, 1, 0)
    out = img.transform((w + 12, h), Image.AFFINE, data, resample=Image.NEAREST, fillcolor=(0, 0, 0, 0))
    return out.crop((6, 0, 38, h))

def clear_legs(img):
    img = img.copy()
    d = ImageDraw.Draw(img)
    d.rectangle([0, 36, 31, 47], fill=(0, 0, 0, 0))
    return img, d

def legs_lunge(d):
    rect(d, 5, 40, 10, 44, DDGREY)
    rect(d, 20, 36, 25, 43, DDGREY)
    rect(d, 4, 44, 10, 47, BLACK)
    rect(d, 19, 43, 26, 46, BLACK)

def legs_walk_a(d):
    rect(d, 6, 38, 11, 44, DDGREY)
    rect(d, 19, 36, 24, 43, DDGREY)
    rect(d, 5, 44, 12, 47, BLACK)
    rect(d, 18, 43, 25, 46, BLACK)

def legs_walk_b(d):
    rect(d, 12, 36, 17, 43, DDGREY)
    rect(d, 18, 38, 23, 44, DDGREY)
    rect(d, 11, 43, 18, 46, BLACK)
    rect(d, 17, 44, 24, 47, BLACK)

base = draw_swordsman()
base.save(os.path.join(SPR, "swordsman.png")); print("  swordsman.png")
img, d = clear_legs(base); legs_walk_a(d); img.save(os.path.join(SPR, "swordsman_walk_a.png")); print("  swordsman_walk_a.png")
img, d = clear_legs(base); legs_walk_b(d); img.save(os.path.join(SPR, "swordsman_walk_b.png")); print("  swordsman_walk_b.png")
shear(base, -0.28).save(os.path.join(SPR, "swordsman_windup.png")); print("  swordsman_windup.png")
img, d = clear_legs(base); legs_lunge(d); shear(img, 0.25).save(os.path.join(SPR, "swordsman_strike.png")); print("  swordsman_strike.png")
shear(base, -0.28).save(os.path.join(SPR, "swordsman_hurt.png")); print("  swordsman_hurt.png")
dead = base.rotate(-90, expand=True, resample=Image.NEAREST).crop((0, 4, 48, 28))
dead.save(os.path.join(SPR, "swordsman_dead.png")); print("  swordsman_dead.png", dead.size)
