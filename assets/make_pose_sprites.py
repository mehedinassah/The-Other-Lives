#!/usr/bin/env python3
"""Stage 1 pose frames - TEMPORARY PLACEHOLDER ART.
These are generated from the idle sprites (shear / leg redraw / rotate),
so each state looks different in-game and the animation system can be
built and tested now. They are NOT finished art: proper hand-drawn
pixel-art poses should replace them later, keeping the same filenames
and sizes, so no code changes are needed then.

Player poses (32x48, except dead 48x24):
  jump, fall, crouch, dodge, attack, hurt, dead
Enemy poses (32x48, except dead 48x24):
  windup, strike, hurt, dead
"""
from PIL import Image, ImageDraw
import os

BASE = os.path.dirname(__file__)
SPR = os.path.join(BASE, "sprites")

DBLUE = (42, 90, 158, 255)
DRED = (158, 40, 40, 255)
BLACK = (20, 20, 28, 255)
DARK = (26, 26, 46, 255)

def rect(d, x0, y0, x1, y1, color):
    d.rectangle([x0, y0, x1, y1], fill=color)

def load(name):
    return Image.open(os.path.join(SPR, name)).convert("RGBA")

def shear(img, amount):
    """Lean the sprite: positive amount leans right (forward)."""
    w, h = img.size
    # AFFINE: x' = x + amount * (h - y)  -> top moves most, feet stay.
    data = (1, amount, -amount * h, 0, 1, 0)
    out = img.transform((w + 12, h), Image.AFFINE, data, resample=Image.NEAREST, fillcolor=(0, 0, 0, 0))
    # Crop back to 32 wide, centred on the feet.
    return out.crop((6, 0, 38, h))

def clear_legs(img):
    img = img.copy()
    d = ImageDraw.Draw(img)
    d.rectangle([0, 36, 31, 47], fill=(0, 0, 0, 0))
    return img, d

def legs_tucked(d, color):
    # Both knees up, feet tucked under the body (jump).
    rect(d, 10, 38, 15, 42, color)
    rect(d, 17, 38, 22, 42, color)
    rect(d, 9, 42, 15, 45, BLACK)
    rect(d, 17, 42, 23, 45, BLACK)

def legs_dangling(d, color):
    # Legs straight down, feet pointing down (fall).
    rect(d, 9, 36, 14, 45, color)
    rect(d, 18, 36, 23, 45, color)
    rect(d, 9, 45, 14, 47, BLACK)
    rect(d, 18, 45, 23, 47, BLACK)

def legs_lunge(d, color):
    # Front leg forward, back leg stretched behind (dodge / attack).
    rect(d, 5, 40, 10, 44, color)
    rect(d, 20, 36, 25, 43, color)
    rect(d, 4, 44, 10, 47, BLACK)
    rect(d, 19, 43, 26, 46, BLACK)

def make_dead(src, dst):
    img = load(src)
    # Lie flat: rotate 90 deg clockwise, so head is to the right.
    dead = img.rotate(-90, expand=True, resample=Image.NEAREST)
    # Result is 48x32; crop to 48x24 keeping the body low in the frame.
    dead = dead.crop((0, 4, 48, 28))
    dead.save(os.path.join(SPR, dst))
    print(" ", dst, dead.size)

def make_crouch(src, dst, leg_color):
    img = load(src)
    out = Image.new("RGBA", (32, 48), (0, 0, 0, 0))
    # Head + torso shifted down 10px, legs bent wide and low.
    top = img.crop((0, 0, 32, 36))
    out.paste(top, (0, 10), top)
    d = ImageDraw.Draw(out)
    rect(d, 6, 42, 13, 46, leg_color)
    rect(d, 19, 42, 26, 46, leg_color)
    rect(d, 5, 46, 13, 47, BLACK)
    rect(d, 19, 46, 27, 47, BLACK)
    out.save(os.path.join(SPR, dst))
    print(" ", dst)

# ---- Player ----
base = load("player.png")
img, d = clear_legs(base); legs_tucked(d, DBLUE); img.save(os.path.join(SPR, "player_jump.png")); print("  player_jump.png")
img, d = clear_legs(base); legs_dangling(d, DBLUE); img.save(os.path.join(SPR, "player_fall.png")); print("  player_fall.png")
img, d = clear_legs(base); legs_lunge(d, DBLUE); img = shear(img, 0.25); img.save(os.path.join(SPR, "player_dodge.png")); print("  player_dodge.png")
img, d = clear_legs(base); legs_lunge(d, DBLUE); img = shear(img, 0.18); img.save(os.path.join(SPR, "player_attack.png")); print("  player_attack.png")
hurt = shear(base, -0.28); hurt.save(os.path.join(SPR, "player_hurt.png")); print("  player_hurt.png")
make_crouch("player.png", "player_crouch.png", DBLUE)
make_dead("player.png", "player_dead.png")

# ---- Enemy ----
base_e = load("enemy.png")
windup = shear(base_e, -0.28); windup.save(os.path.join(SPR, "enemy_windup.png")); print("  enemy_windup.png")
img, d = clear_legs(base_e); legs_lunge(d, DRED); img = shear(img, 0.25); img.save(os.path.join(SPR, "enemy_strike.png")); print("  enemy_strike.png")
hurt_e = shear(base_e, -0.28); hurt_e.save(os.path.join(SPR, "enemy_hurt.png")); print("  enemy_hurt.png")
make_dead("enemy.png", "enemy_dead.png")
