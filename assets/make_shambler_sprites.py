#!/usr/bin/env python3
"""Shambler ("Gravewalker") enemy sprite set - Phase 3 Publishable Feel.
A slow, lurching gravewalker: sickly green skin, hunched wide shoulders,
tattered grey-green rags, a big rusty cleaver dragged at its side.
Distinct from the swordsman: hunched/wide silhouette, green palette,
no helmet, cleaver instead of a sword. 7 poses, 32x48, <=16 colours.
Original pixel art drawn in code (same convention as make_archer_sprites.py).
"""
from PIL import Image, ImageDraw
import os

BASE = os.path.dirname(__file__)
SPR = os.path.join(BASE, "sprites", "enemies")
os.makedirs(SPR, exist_ok=True)

OUTLINE = (12, 14, 20, 255)
SKIN = (110, 140, 80, 255)
SKIN_D = (70, 95, 50, 255)
SKIN_L = (150, 175, 110, 255)
RAG = (58, 62, 58, 255)
RAG_D = (38, 42, 38, 255)
BONE = (210, 205, 180, 255)
EYE = (190, 255, 120, 255)
BLADE = (170, 175, 180, 255)
RUST = (140, 90, 50, 255)
HANDLE = (100, 65, 35, 255)

def rect(d, x0, y0, x1, y1, color):
    d.rectangle([x0, y0, x1, y1], fill=color)

def new(w, h):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)

def body(d, lean=0, leg_a=0, leg_b=0, arm_raise=0, cleaver="drag"):
    """Shared hunched body. lean shifts the torso, leg_a/leg_b shift the
    feet, arm_raise lifts the right arm (0 = hanging, 1 = raised),
    cleaver: 'drag' | 'up' | 'swing'."""
    # hunched back hump (wide shoulders)
    rect(d, 3 + lean, 13, 27 + lean, 21, RAG)
    rect(d, 3 + lean, 13, 7 + lean, 21, RAG_D)
    rect(d, 5 + lean, 14, 25 + lean, 15, RAG_D)
    # head pushed forward, low (side view, facing right)
    rect(d, 16 + lean, 5, 24 + lean, 13, SKIN)
    rect(d, 16 + lean, 5, 19 + lean, 7, BONE)  # bald bone patch
    rect(d, 20 + lean, 9, 21 + lean, 10, EYE)
    rect(d, 23 + lean, 9, 23 + lean, 10, EYE)
    rect(d, 19 + lean, 12, 23 + lean, 13, OUTLINE)  # grim mouth
    rect(d, 20 + lean, 12, 20 + lean, 12, BONE)
    rect(d, 22 + lean, 12, 22 + lean, 12, BONE)
    # torso rags
    rect(d, 6 + lean, 20, 26 + lean, 36, RAG)
    rect(d, 6 + lean, 20, 9 + lean, 36, RAG_D)
    rect(d, 6 + lean, 33, 26 + lean, 35, RAG_D)  # tattered belt
    rect(d, 12 + lean, 24, 15 + lean, 27, SKIN_D)  # torn chest, green skin
    # left arm hanging long
    rect(d, 4 + lean, 22, 8 + lean, 36, SKIN_D)
    rect(d, 4 + lean, 36, 8 + lean, 39, BONE)  # bony hand
    # legs
    rect(d, 9 + leg_a, 36, 13 + leg_a, 46, RAG_D)
    rect(d, 17 + leg_b, 36, 21 + leg_b, 46, RAG)
    rect(d, 8 + leg_a, 45, 14 + leg_a, 47, OUTLINE)
    rect(d, 16 + leg_b, 45, 22 + leg_b, 47, OUTLINE)
    # right arm + cleaver
    if arm_raise == 0:
        rect(d, 24 + lean, 22, 28 + lean, 33, SKIN)
        rect(d, 25 + lean, 32, 28 + lean, 35, BONE)
    if cleaver == "drag":
        rect(d, 26 + lean, 30, 28 + lean, 36, HANDLE)
        rect(d, 24 + lean, 36, 31 + lean, 45, BLADE)
        rect(d, 24 + lean, 36, 31 + lean, 38, RUST)
        rect(d, 27 + lean, 41, 29 + lean, 43, RUST)
    elif cleaver == "up":
        # both arms up, cleaver overhead pointing up-right
        rect(d, 24 + lean, 8, 28 + lean, 20, SKIN)
        rect(d, 20 + lean, 2, 22 + lean, 9, HANDLE)
        rect(d, 20 + lean, 0, 27 + lean, 3, BLADE)
        rect(d, 20 + lean, 0, 22 + lean, 3, RUST)
    elif cleaver == "swing":
        # arm extended forward, blade horizontal at chest height
        rect(d, 22 + lean, 20, 29 + lean, 23, SKIN)
        rect(d, 29 + lean, 20, 31 + lean, 23, BONE)
        rect(d, 27 + lean, 21, 29 + lean, 22, HANDLE)
        rect(d, 24 + lean, 19, 31 + lean, 21, BLADE)
        rect(d, 24 + lean, 19, 26 + lean, 21, RUST)

def draw_idle():
    img, d = new(32, 48)
    body(d)
    return img

def draw_walk_a():
    img, d = new(32, 48)
    body(d, lean=1, leg_a=2, leg_b=-2)
    return img

def draw_walk_b():
    img, d = new(32, 48)
    body(d, lean=-1, leg_a=-2, leg_b=2)
    return img

def draw_windup():
    """Cleaver raised overhead, body arched back - the long telegraph
    for the heavy swing (dmg 2)."""
    img, d = new(32, 48)
    body(d, lean=-2, leg_a=-1, leg_b=1, arm_raise=1, cleaver="up")
    # glow: pale green eyes flare while winding up
    rect(d, 19, 9, 21, 10, SKIN_L)
    return img

def draw_strike():
    """Cleaver swung down-forward."""
    img, d = new(32, 48)
    body(d, lean=2, leg_a=2, leg_b=-1, cleaver="swing")
    return img

def draw_cleave_arc():
    """Cleaver swing arc for the AttackVisual: 44x28, a diagonal
    cleaver blade sweeping down."""
    img, d = new(44, 28)
    rect(d, 4, 20, 40, 23, BLADE)
    rect(d, 4, 20, 12, 23, RUST)
    rect(d, 36, 18, 43, 24, BLADE)
    rect(d, 0, 22, 6, 25, HANDLE)
    rect(d, 20, 8, 30, 12, (220, 225, 230, 255))
    return img

def shear(img, amount):
    w, h = img.size
    data = (1, amount, -amount * h, 0, 1, 0)
    out = img.transform((w + 12, h), Image.AFFINE, data, resample=Image.NEAREST, fillcolor=(0, 0, 0, 0))
    return out.crop((6, 0, 38, h))

base = draw_idle()
base.save(os.path.join(SPR, "shambler.png")); print("  shambler.png")
draw_walk_a().save(os.path.join(SPR, "shambler_walk_a.png")); print("  shambler_walk_a.png")
draw_walk_b().save(os.path.join(SPR, "shambler_walk_b.png")); print("  shambler_walk_b.png")
draw_windup().save(os.path.join(SPR, "shambler_windup.png")); print("  shambler_windup.png")
draw_strike().save(os.path.join(SPR, "shambler_strike.png")); print("  shambler_strike.png")
shear(base, -0.28).save(os.path.join(SPR, "shambler_hurt.png")); print("  shambler_hurt.png")
dead = base.rotate(-90, expand=True, resample=Image.NEAREST).crop((0, 4, 48, 28))
dead.save(os.path.join(SPR, "shambler_dead.png")); print("  shambler_dead.png", dead.size)
draw_cleave_arc().save(os.path.join(SPR, "shambler_cleave.png")); print("  shambler_cleave.png")
