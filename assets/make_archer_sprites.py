#!/usr/bin/env python3
"""Archer enemy sprite set (TEMPORARY PLACEHOLDER ART).
A hooded archer in dark navy/purple, bow in hand. Distinct from the
swordsman: a cloak and hood instead of a helmet, a bow instead of a sword.
Poses: idle (bow held down), aim (bow drawn, arrow nocked), hurt, dead.
Arrow: small 24x8 arrow. Proper hand-drawn art can replace these later
with the same filenames.
"""
from PIL import Image, ImageDraw
import os

BASE = os.path.dirname(__file__)
SPR = os.path.join(BASE, "sprites", "enemies")
os.makedirs(SPR, exist_ok=True)

NAVY = (24, 26, 52, 255)
PURPLE = (62, 48, 104, 255)
DPURPLE = (40, 32, 72, 255)
DDPURPLE = (28, 22, 52, 255)
GOLD = (212, 172, 60, 255)
DARK = (14, 14, 26, 255)
EYE = (190, 210, 255, 255)
BROWN = (122, 74, 33, 255)
SHAFT = (150, 110, 60, 255)
STRING = (225, 225, 215, 255)
GREY = (200, 208, 216, 255)
RED = (178, 40, 40, 255)
BLACK = (16, 16, 24, 255)

def rect(d, x0, y0, x1, y1, color):
    d.rectangle([x0, y0, x1, y1], fill=color)

def new(w, h):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)

def draw_archer():
    """Hooded figure facing right, bow held down at its side."""
    img, d = new(32, 48)
    # pointed hood
    rect(d, 14, 0, 17, 3, NAVY)
    rect(d, 12, 3, 19, 6, NAVY)
    rect(d, 10, 6, 21, 10, PURPLE)
    rect(d, 8, 10, 23, 15, PURPLE)
    rect(d, 8, 10, 11, 15, DPURPLE)  # hood shading, left side
    # shadowed face, two pale eyes
    rect(d, 11, 14, 20, 19, DARK)
    rect(d, 13, 16, 14, 16, EYE)
    rect(d, 18, 16, 19, 16, EYE)
    # neck / gold clasp
    rect(d, 13, 19, 18, 22, GOLD)
    # cloak: purple body, dark outline, darker left side
    rect(d, 7, 20, 24, 38, NAVY)
    rect(d, 8, 21, 23, 37, PURPLE)
    rect(d, 8, 21, 11, 37, DPURPLE)
    # gold hem trim
    rect(d, 8, 36, 23, 37, GOLD)
    # left arm hanging
    rect(d, 5, 24, 8, 33, DPURPLE)
    # right arm reaching down to the bow
    rect(d, 24, 26, 27, 33, DPURPLE)
    # cloak skirt + boots
    rect(d, 8, 38, 23, 44, DPURPLE)
    rect(d, 14, 38, 17, 44, DPURPLE)  # skirt slit shadow
    rect(d, 9, 44, 14, 47, BLACK)
    rect(d, 18, 44, 23, 47, BLACK)
    # bow held vertically at the right side: curved limb + string
    d.arc([22, 20, 31, 42], start=-75, end=75, fill=BROWN, width=2)
    d.line([(28, 21), (28, 41)], fill=STRING, width=1)
    return img

def draw_aim():
    """Same figure, bow drawn horizontally with an arrow nocked."""
    img, d = new(32, 48)
    # pointed hood
    rect(d, 14, 0, 17, 3, NAVY)
    rect(d, 12, 3, 19, 6, NAVY)
    rect(d, 10, 6, 21, 10, PURPLE)
    rect(d, 8, 10, 23, 15, PURPLE)
    rect(d, 8, 10, 11, 15, DPURPLE)
    # shadowed face, two pale eyes
    rect(d, 11, 14, 20, 19, DARK)
    rect(d, 13, 16, 14, 16, EYE)
    rect(d, 18, 16, 19, 16, EYE)
    # neck / gold clasp
    rect(d, 13, 19, 18, 22, GOLD)
    # cloak
    rect(d, 7, 20, 24, 38, NAVY)
    rect(d, 8, 21, 23, 37, PURPLE)
    rect(d, 8, 21, 11, 37, DPURPLE)
    rect(d, 8, 36, 23, 37, GOLD)
    # left arm braced across the body
    rect(d, 5, 24, 8, 32, DPURPLE)
    rect(d, 8, 28, 16, 31, DPURPLE)
    # right arm extended forward, drawing the string
    rect(d, 20, 24, 26, 27, DPURPLE)
    # cloak skirt + boots
    rect(d, 8, 38, 23, 44, DPURPLE)
    rect(d, 14, 38, 17, 44, DPURPLE)
    rect(d, 9, 44, 14, 47, BLACK)
    rect(d, 18, 44, 23, 47, BLACK)
    # bow drawn horizontally in front: limb bulging right, string vertical
    d.arc([16, 14, 30, 38], start=-75, end=75, fill=BROWN, width=2)
    d.line([(25, 15), (25, 37)], fill=STRING, width=1)
    # nocked arrow pointing right at chest height
    rect(d, 6, 25, 27, 26, SHAFT)
    d.polygon([(27, 24), (31, 25), (31, 26), (27, 27)], fill=GREY)
    d.polygon([(6, 23), (10, 25), (10, 26), (6, 28)], fill=RED)
    return img

def draw_arrow():
    """Small arrow, 24x8, pointing right."""
    img, d = new(24, 8)
    rect(d, 4, 3, 18, 4, SHAFT)
    d.polygon([(18, 1), (23, 3), (23, 4), (18, 6)], fill=GREY)
    d.polygon([(0, 1), (4, 3), (4, 4), (0, 6)], fill=RED)
    return img

def shear(img, amount):
    w, h = img.size
    data = (1, amount, -amount * h, 0, 1, 0)
    out = img.transform((w + 12, h), Image.AFFINE, data, resample=Image.NEAREST, fillcolor=(0, 0, 0, 0))
    return out.crop((6, 0, 38, h))

base = draw_archer()
base.save(os.path.join(SPR, "archer.png")); print("  archer.png")
draw_aim().save(os.path.join(SPR, "archer_aim.png")); print("  archer_aim.png")
shear(base, -0.28).save(os.path.join(SPR, "archer_hurt.png")); print("  archer_hurt.png")
dead = base.rotate(-90, expand=True, resample=Image.NEAREST).crop((0, 4, 48, 28))
dead.save(os.path.join(SPR, "archer_dead.png")); print("  archer_dead.png", dead.size)
draw_arrow().save(os.path.join(SPR, "arrow.png")); print("  arrow.png")
