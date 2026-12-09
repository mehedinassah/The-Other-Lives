#!/usr/bin/env python3
"""Whip enemy ("Lashwraith") sprite set - Phase 3 Publishable Feel.
A tall, thin figure in dark violet with crimson trim and a wide-brim
hat, dragging a long braided whip behind it. Distinct from the
swordsman: tall/thin silhouette, wide-brim hat, no sword, whip instead
of a blade. 7 poses, 32x48, <=16 colours, plus a long lash streak
sprite for the attack visual. Original pixel art drawn in code (same
convention as make_archer_sprites.py).
"""
from PIL import Image, ImageDraw
import os

BASE = os.path.dirname(__file__)
SPR = os.path.join(BASE, "sprites", "enemies")
os.makedirs(SPR, exist_ok=True)

OUTLINE = (12, 12, 20, 255)
ROBE = (58, 36, 90, 255)
ROBE_D = (36, 22, 60, 255)
ROBE_L = (88, 58, 140, 255)
CRIMSON = (168, 50, 64, 255)
CRIMSON_D = (120, 32, 44, 255)
PALE = (205, 195, 215, 255)
FACE_D = (16, 12, 24, 255)
EYE = (255, 70, 70, 255)
WHIP = (120, 50, 45, 255)
WHIP_L = (170, 80, 60, 255)
GOLD = (212, 172, 60, 255)
BOOT = (20, 16, 28, 255)

def rect(d, x0, y0, x1, y1, color):
    d.rectangle([x0, y0, x1, y1], fill=color)

def new(w, h):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)

def body(d, lean=0, step=0, whip="drag"):
    """Shared tall thin body. step shifts the boots, whip: 'drag' |
    'up' (raised overhead) | 'lash' (extended forward)."""
    # wide-brim hat
    rect(d, 5 + lean, 7, 26 + lean, 9, ROBE_D)
    rect(d, 12 + lean, 0, 19 + lean, 7, ROBE)
    rect(d, 12 + lean, 5, 19 + lean, 7, CRIMSON)
    rect(d, 16 + lean, 0, 17 + lean, 1, GOLD)  # hat pin
    # shadowed face, two crimson eyes
    rect(d, 12 + lean, 9, 19 + lean, 15, FACE_D)
    rect(d, 13 + lean, 11, 14 + lean, 11, EYE)
    rect(d, 17 + lean, 11, 18 + lean, 11, EYE)
    # long robe
    rect(d, 9 + lean, 15, 22 + lean, 42, ROBE)
    rect(d, 9 + lean, 15, 12 + lean, 42, ROBE_D)
    rect(d, 15 + lean, 15, 16 + lean, 42, ROBE_L)
    rect(d, 9 + lean, 40, 22 + lean, 42, CRIMSON)
    rect(d, 9 + lean, 36, 22 + lean, 37, CRIMSON_D)
    # left arm hanging
    rect(d, 7 + lean, 18, 10 + lean, 30, ROBE_D)
    rect(d, 7 + lean, 29, 10 + lean, 31, PALE)
    # boots peeking under the robe
    rect(d, 10 + step, 42, 14 + step, 47, BOOT)
    rect(d, 17 - step, 42, 21 - step, 47, BOOT)
    # right arm + whip
    if whip == "drag":
        rect(d, 22 + lean, 20, 26 + lean, 28, ROBE_D)
        rect(d, 24 + lean, 27, 27 + lean, 30, PALE)
        # whip dragged on the ground behind (to the left)
        rect(d, 25 + lean, 30, 27 + lean, 35, WHIP)
        rect(d, 22 + lean, 35, 26 + lean, 37, WHIP)
        rect(d, 16 + lean, 38, 23 + lean, 40, WHIP)
        rect(d, 10 + lean, 41, 17 + lean, 43, WHIP)
        rect(d, 8 + lean, 41, 10 + lean, 43, WHIP_L)  # barbed tip
        rect(d, 7 + lean, 40, 8 + lean, 41, GOLD)
    elif whip == "up":
        # arm raised, whip coiled overhead
        rect(d, 22 + lean, 8, 26 + lean, 19, ROBE_D)
        rect(d, 23 + lean, 6, 26 + lean, 9, PALE)
        d.arc([14 + lean, 0, 30 + lean, 14], start=180, end=360, fill=WHIP, width=2)
        rect(d, 28 + lean, 2, 30 + lean, 4, WHIP_L)
        rect(d, 14 + lean, 6, 16 + lean, 8, WHIP_L)
    elif whip == "lash":
        # arm extended forward, whip stretched out to the right
        rect(d, 20 + lean, 19, 29 + lean, 22, ROBE_D)
        rect(d, 28 + lean, 19, 31 + lean, 22, PALE)
        rect(d, 24 + lean, 20, 31 + lean, 21, WHIP)
        rect(d, 30 + lean, 19, 31 + lean, 22, WHIP_L)
        rect(d, 31 + lean, 19, 31 + lean, 19, GOLD)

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
    """Whip raised overhead, coiled - the telegraph."""
    img, d = new(32, 48)
    body(d, lean=-1, whip="up")
    rect(d, 13, 11, 14, 11, (255, 160, 160, 255))
    return img

def draw_strike():
    """Whip lashed out forward."""
    img, d = new(32, 48)
    body(d, lean=2, whip="lash")
    return img

def draw_lash_streak():
    """Long whip-crack streak for the AttackVisual: 170x24, a wavy
    lash line with a barbed gold tip at the far end."""
    img, d = new(170, 24)
    for x in range(0, 158):
        y = 11 + int(2.5 * ((x % 16) / 16.0)) if (x // 16) % 2 == 0 else 11 - int(2.5 * ((x % 16) / 16.0))
        rect(d, x, y, x, y + 1, WHIP)
    rect(d, 158, 8, 166, 9, WHIP_L)
    rect(d, 166, 7, 169, 10, GOLD)
    rect(d, 0, 11, 6, 12, WHIP_L)
    return img

def shear(img, amount):
    w, h = img.size
    data = (1, amount, -amount * h, 0, 1, 0)
    out = img.transform((w + 12, h), Image.AFFINE, data, resample=Image.NEAREST, fillcolor=(0, 0, 0, 0))
    return out.crop((6, 0, 38, h))

base = draw_idle()
base.save(os.path.join(SPR, "lashwraith.png")); print("  lashwraith.png")
draw_walk_a().save(os.path.join(SPR, "lashwraith_walk_a.png")); print("  lashwraith_walk_a.png")
draw_walk_b().save(os.path.join(SPR, "lashwraith_walk_b.png")); print("  lashwraith_walk_b.png")
draw_windup().save(os.path.join(SPR, "lashwraith_windup.png")); print("  lashwraith_windup.png")
draw_strike().save(os.path.join(SPR, "lashwraith_strike.png")); print("  lashwraith_strike.png")
shear(base, -0.28).save(os.path.join(SPR, "lashwraith_hurt.png")); print("  lashwraith_hurt.png")
dead = base.rotate(-90, expand=True, resample=Image.NEAREST).crop((0, 4, 48, 28))
dead.save(os.path.join(SPR, "lashwraith_dead.png")); print("  lashwraith_dead.png", dead.size)
draw_lash_streak().save(os.path.join(SPR, "lashwraith_lash.png")); print("  lashwraith_lash.png")
