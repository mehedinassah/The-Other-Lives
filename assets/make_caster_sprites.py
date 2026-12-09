#!/usr/bin/env python3
"""Caster ("Hexer") sprite set - Phase 3 Publishable Feel.
A hooded figure in magenta-violet with a tall pointed hat, holding a
staff topped with a glowing hex orb. Distinct from the archer: magenta
(not navy) robe, pointed hat (not hood), staff + orb (not bow). 7
poses, 32x48, <=16 colours, plus the 16x16 hex orb projectile sprite.
Original pixel art drawn in code (same convention as
make_archer_sprites.py).
"""
from PIL import Image, ImageDraw
import os

BASE = os.path.dirname(__file__)
SPR = os.path.join(BASE, "sprites", "enemies")
os.makedirs(SPR, exist_ok=True)

OUTLINE = (12, 10, 20, 255)
ROBE = (138, 79, 208, 255)
ROBE_D = (88, 48, 150, 255)
ROBE_L = (190, 120, 240, 255)
TRIM = (230, 120, 255, 255)
FACE_D = (18, 10, 30, 255)
EYE = (220, 180, 255, 255)
STAFF = (110, 75, 40, 255)
STAFF_D = (75, 50, 25, 255)
ORB = (230, 120, 255, 255)
ORB_CORE = (255, 255, 255, 255)
BOOT = (20, 16, 28, 255)

def rect(d, x0, y0, x1, y1, color):
    d.rectangle([x0, y0, x1, y1], fill=color)

def new(w, h):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)

def body(d, lean=0, step=0, cast="idle"):
    """Shared robed body. cast: 'idle' | 'windup' (orb charging big
    overhead) | 'release' (orb just loosed, staff thrust forward)."""
    # tall pointed hat, tip leaning right
    rect(d, 13 + lean, 0, 18 + lean, 6, ROBE)
    rect(d, 15 + lean, 0, 17 + lean, 2, ROBE_L)
    rect(d, 11 + lean, 6, 20 + lean, 9, ROBE_D)
    rect(d, 12 + lean, 6, 19 + lean, 8, TRIM)
    # shadowed face, two violet eyes
    rect(d, 12 + lean, 9, 19 + lean, 15, FACE_D)
    rect(d, 14 + lean, 11, 15 + lean, 11, EYE)
    rect(d, 17 + lean, 11, 18 + lean, 11, EYE)
    # robe
    rect(d, 8 + lean, 15, 23 + lean, 42, ROBE)
    rect(d, 8 + lean, 15, 11 + lean, 42, ROBE_D)
    rect(d, 15 + lean, 15, 16 + lean, 42, ROBE_L)
    rect(d, 8 + lean, 40, 23 + lean, 42, TRIM)
    # runes down the robe
    rect(d, 18 + lean, 20, 19 + lean, 21, TRIM)
    rect(d, 18 + lean, 26, 19 + lean, 27, TRIM)
    rect(d, 18 + lean, 32, 19 + lean, 33, TRIM)
    # left arm hanging
    rect(d, 6 + lean, 18, 9 + lean, 30, ROBE_D)
    rect(d, 6 + lean, 29, 9 + lean, 31, (205, 195, 215, 255))
    # boots peeking under the robe
    rect(d, 10 + step, 42, 14 + step, 47, BOOT)
    rect(d, 17 - step, 42, 21 - step, 47, BOOT)
    # right arm + staff + orb
    if cast == "idle":
        rect(d, 22 + lean, 20, 26 + lean, 27, ROBE_D)
        rect(d, 24 + lean, 26, 27 + lean, 29, (205, 195, 215, 255))
        rect(d, 27 + lean, 12, 28 + lean, 44, STAFF)
        rect(d, 27 + lean, 12, 28 + lean, 14, STAFF_D)
        rect(d, 25 + lean, 8, 30 + lean, 13, ORB)
        rect(d, 27 + lean, 10, 28 + lean, 11, ORB_CORE)
    elif cast == "windup":
        # both arms raised, orb huge and bright above the staff
        rect(d, 22 + lean, 10, 26 + lean, 20, ROBE_D)
        rect(d, 5 + lean, 16, 9 + lean, 24, ROBE_D)
        rect(d, 27 + lean, 12, 28 + lean, 44, STAFF)
        rect(d, 24 + lean, 3, 31 + lean, 10, ORB)
        rect(d, 26 + lean, 5, 28 + lean, 7, ORB_CORE)
        rect(d, 23 + lean, 5, 24 + lean, 6, TRIM)
        rect(d, 31 + lean, 5, 31 + lean, 6, TRIM)
        rect(d, 26 + lean, 1, 28 + lean, 2, TRIM)
    elif cast == "release":
        # staff thrust forward, orb just loosed at the right edge
        rect(d, 20 + lean, 19, 29 + lean, 22, ROBE_D)
        rect(d, 28 + lean, 19, 31 + lean, 22, (205, 195, 215, 255))
        rect(d, 27 + lean, 12, 28 + lean, 30, STAFF)
        rect(d, 24 + lean, 30, 28 + lean, 44, STAFF)
        rect(d, 29 + lean, 19, 31 + lean, 21, ORB)

def draw_idle():
    img, d = new(32, 48)
    body(d)
    return img

def draw_walk_a():
    img, d = new(32, 48)
    body(d, lean=1, step=2)
    return img

def draw_walk_b():
    img, d = new(32, 48)
    body(d, lean=-1, step=-2)
    return img

def draw_windup():
    """Casting: orb charging big overhead - the 0.8s telegraph."""
    img, d = new(32, 48)
    body(d, lean=-1, cast="windup")
    return img

def draw_strike():
    """Release: staff thrust forward, orb loosed."""
    img, d = new(32, 48)
    body(d, lean=2, cast="release")
    return img

def draw_orb():
    """Hex orb projectile, 16x16: magenta orb, white core, wisps."""
    img, d = new(16, 16)
    rect(d, 4, 2, 11, 13, ORB)
    rect(d, 2, 4, 13, 11, ORB)
    rect(d, 6, 6, 9, 9, ORB_CORE)
    rect(d, 7, 7, 8, 8, (255, 255, 255, 255))
    rect(d, 3, 5, 3, 6, TRIM)
    rect(d, 12, 9, 12, 10, TRIM)
    rect(d, 5, 14, 6, 15, TRIM)
    rect(d, 10, 0, 11, 1, TRIM)
    return img

def shear(img, amount):
    w, h = img.size
    data = (1, amount, -amount * h, 0, 1, 0)
    out = img.transform((w + 12, h), Image.AFFINE, data, resample=Image.NEAREST, fillcolor=(0, 0, 0, 0))
    return out.crop((6, 0, 38, h))

base = draw_idle()
base.save(os.path.join(SPR, "hexer.png")); print("  hexer.png")
draw_walk_a().save(os.path.join(SPR, "hexer_walk_a.png")); print("  hexer_walk_a.png")
draw_walk_b().save(os.path.join(SPR, "hexer_walk_b.png")); print("  hexer_walk_b.png")
draw_windup().save(os.path.join(SPR, "hexer_windup.png")); print("  hexer_windup.png")
draw_strike().save(os.path.join(SPR, "hexer_strike.png")); print("  hexer_strike.png")
shear(base, -0.28).save(os.path.join(SPR, "hexer_hurt.png")); print("  hexer_hurt.png")
dead = base.rotate(-90, expand=True, resample=Image.NEAREST).crop((0, 4, 48, 28))
dead.save(os.path.join(SPR, "hexer_dead.png")); print("  hexer_dead.png", dead.size)
draw_orb().save(os.path.join(SPR, "hex_orb.png")); print("  hex_orb.png")
