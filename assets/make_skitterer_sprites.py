#!/usr/bin/env python3
"""Skitterer ("Skitterling") sprite set - Phase 3 Publishable Feel.
A small, fast beetle-like creature: low flat amber shell, six legs,
glowing orange eyes, pale mandibles. Distinct from every other enemy:
it is SHORT (32x32 canvas, ~20px tall body) and wide, built for tight
corridors. 7 poses, 32x32, <=16 colours. Original pixel art drawn in
code (same convention as make_archer_sprites.py).
"""
from PIL import Image, ImageDraw
import os

BASE = os.path.dirname(__file__)
SPR = os.path.join(BASE, "sprites", "enemies")
os.makedirs(SPR, exist_ok=True)

OUTLINE = (14, 10, 8, 255)
SHELL = (216, 138, 42, 255)
SHELL_D = (150, 90, 25, 255)
SHELL_L = (240, 180, 80, 255)
LEG = (60, 40, 20, 255)
EYE = (255, 160, 40, 255)
MAND = (230, 220, 190, 255)
BELLY = (90, 55, 20, 255)

def rect(d, x0, y0, x1, y1, color):
    d.rectangle([x0, y0, x1, y1], fill=color)

def new(w, h):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)

def legs(d, phase, yoff=0):
    """Six thin legs, alternating with the walk phase."""
    # left-side legs angle down-left, right-side legs down-right
    if phase == 0:
        left = [(8, 20, 5, 27), (13, 21, 11, 28), (18, 21, 17, 28)]
        right = [(14, 21, 16, 28), (19, 21, 21, 28), (23, 20, 26, 27)]
    else:
        left = [(8, 20, 6, 26), (13, 21, 12, 27), (18, 21, 18, 27)]
        right = [(14, 21, 15, 27), (19, 21, 20, 27), (23, 20, 25, 26)]
    for (x0, y0, x1, y1) in left + right:
        d.line([(x0, y0 + yoff), (x1, y1 + yoff)], fill=LEG, width=1)

def body(d, yoff=0, stretch=0, rear=0):
    """Low wide shell. stretch lengthens it (lunge), rear lifts the
    front (windup)."""
    x0 = 6 - stretch
    x1 = 26 + stretch
    # shell dome
    rect(d, x0 + 2, 12 + yoff - rear, x1 - 2, 14 + yoff - rear, SHELL_L)
    rect(d, x0, 14 + yoff - rear, x1, 20 + yoff, SHELL)
    rect(d, x0 + 2, 20 + yoff, x1 - 2, 22 + yoff, SHELL_D)
    rect(d, x0 + 4, 22 + yoff, x1 - 4, 23 + yoff, BELLY)
    # shell ridge
    rect(d, 12, 13 + yoff - rear, 20, 14 + yoff - rear, SHELL_L)
    rect(d, 14, 15 + yoff - rear, 18, 16 + yoff - rear, SHELL_D)
    # head at the right, mandibles forward
    rect(d, 24 + stretch, 14 + yoff - rear, 28 + stretch, 19 + yoff, SHELL_D)
    rect(d, 28 + stretch, 15 + yoff - rear, 31, 18 + yoff, MAND)
    rect(d, 28 + stretch, 15 + yoff - rear, 29 + stretch, 16 + yoff - rear, MAND)
    # glowing eyes
    rect(d, 25 + stretch, 15 + yoff - rear, 26 + stretch, 16 + yoff - rear, EYE)
    rect(d, 24 + stretch, 16 + yoff - rear, 24 + stretch, 16 + yoff - rear, EYE)
    # antennae
    d.line([(27 + stretch, 13 + yoff - rear), (30 + stretch, 9 + yoff - rear)], fill=LEG, width=1)
    d.line([(25 + stretch, 13 + yoff - rear), (26 + stretch, 9 + yoff - rear)], fill=LEG, width=1)

def draw_idle():
    img, d = new(32, 32)
    legs(d, 0)
    body(d)
    return img

def draw_walk_a():
    img, d = new(32, 32)
    legs(d, 0)
    body(d)
    return img

def draw_walk_b():
    img, d = new(32, 32)
    legs(d, 1, yoff=1)
    body(d, yoff=1)
    return img

def draw_windup():
    """Reared up on its back legs, mandibles open - the telegraph."""
    img, d = new(32, 32)
    legs(d, 0)
    body(d, rear=4)
    rect(d, 28, 13, 31, 14, MAND)  # open upper mandible
    return img

def draw_strike():
    """Lunged forward, stretched low."""
    img, d = new(32, 32)
    legs(d, 1)
    body(d, stretch=2)
    return img

def draw_bite():
    """Bite snap for the AttackVisual: 40x20, two amber mandible arcs
    closing on a pale flash."""
    img, d = new(40, 20)
    rect(d, 4, 2, 36, 4, SHELL_L)
    rect(d, 4, 15, 36, 17, SHELL_L)
    rect(d, 30, 4, 38, 15, MAND)
    rect(d, 14, 8, 26, 11, (255, 240, 200, 255))
    return img

def shear(img, amount):
    w, h = img.size
    data = (1, amount, -amount * h, 0, 1, 0)
    out = img.transform((w + 12, h), Image.AFFINE, data, resample=Image.NEAREST, fillcolor=(0, 0, 0, 0))
    return out.crop((6, 0, 38, h))

base = draw_idle()
base.save(os.path.join(SPR, "skitterer.png")); print("  skitterer.png")
draw_walk_a().save(os.path.join(SPR, "skitterer_walk_a.png")); print("  skitterer_walk_a.png")
draw_walk_b().save(os.path.join(SPR, "skitterer_walk_b.png")); print("  skitterer_walk_b.png")
draw_windup().save(os.path.join(SPR, "skitterer_windup.png")); print("  skitterer_windup.png")
draw_strike().save(os.path.join(SPR, "skitterer_strike.png")); print("  skitterer_strike.png")
shear(base, -0.28).save(os.path.join(SPR, "skitterer_hurt.png")); print("  skitterer_hurt.png")
dead = base.rotate(180, expand=True, resample=Image.NEAREST)
dead.save(os.path.join(SPR, "skitterer_dead.png")); print("  skitterer_dead.png", dead.size)
draw_bite().save(os.path.join(SPR, "skitterer_bite.png")); print("  skitterer_bite.png")
