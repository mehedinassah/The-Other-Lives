#!/usr/bin/env python3
"""Step 12 rework - Gatekeeper boss sprite set: FANTASY CREATURE.

Replaces the armoured-human placeholder with a bulky horned drake:
dark scales with gold belly plates and back spikes, folded wings, a
long tail, and glowing red-violet eyes. Noticeably bigger than the old
64x96 figure: every pose is 96x128.

Poses: idle, walk_a, walk_b, windup (rearing, mouth open - fire breath
telegraph), strike (lunging, claw out - triple slash), hurt, kneel
(phase change + defeat), summon (head thrown back, roaring), beam
(eyes blazing - eye-laser telegraph), crouch (coiled, tail raised -
tail-swipe telegraph), tail (tail sweeping forward - tail swipe hit).
Plus the boss projectiles: laser.png (32x10 red-violet bolt) and
fireball.png (20x20 orange fireball), the dropped sword (16x64) and
the floor landing marker (96x16, kept for the scene node).
"""
from PIL import Image, ImageDraw
import os

BASE = os.path.dirname(__file__)
SPR = os.path.join(BASE, "sprites")

SCALE = (46, 50, 72, 255)      # dark scales
SCALE_L = (82, 88, 116, 255)   # scale highlight
SCALE_D = (28, 30, 46, 255)    # scale shadow
GOLD = (242, 194, 48, 255)
GOLD_D = (170, 120, 30, 255)
WING = (62, 46, 88, 255)       # wing membrane, muted purple
WING_D = (44, 32, 66, 255)
EYE = (255, 70, 140, 255)      # glowing red eye
EYE_V = (190, 90, 255, 255)    # violet eye glow
MOUTH = (255, 140, 40, 255)    # open mouth / fire glow
MOUTH_HOT = (255, 220, 120, 255)
CLAW = (200, 208, 216, 255)
DARK = (16, 16, 24, 255)
WHITE = (255, 255, 255, 255)
RED = (178, 40, 40, 255)
GREY = (200, 208, 216, 255)


def rect(d, x0, y0, x1, y1, color):
    d.rectangle([x0, y0, x1, y1], fill=color)


def poly(d, pts, color):
    d.polygon(pts, fill=color)


def new(w, h):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def draw_tail(d, kind):
    """Tail, drawn first (behind the body)."""
    if kind == "raised":
        # Coiled low, tail tip raised high behind - tail-swipe telegraph.
        poly(d, [(38, 78), (30, 62), (16, 48), (8, 40), (12, 50),
                 (24, 62), (34, 78), (42, 88)], SCALE_D)
        poly(d, [(8, 40), (2, 34), (6, 46), (12, 44)], GOLD_D)
    elif kind == "sweep":
        # Tail sweeping forward low across the front of the legs.
        poly(d, [(34, 78), (56, 92), (84, 88), (92, 96), (72, 106),
                 (44, 98), (32, 88)], SCALE_D)
        poly(d, [(84, 88), (94, 92), (88, 102), (80, 96)], GOLD_D)
    else:  # rest: trailing behind, spade tip near the ground
        poly(d, [(38, 74), (32, 90), (16, 100), (4, 98), (8, 108),
                 (26, 104), (40, 88)], SCALE_D)
        poly(d, [(6, 96), (0, 102), (6, 110), (12, 104)], GOLD_D)


def draw_legs(d, kind):
    """Thick digitigrade legs + clawed feet."""
    if kind == "walk_a":
        # near leg forward, far leg lifted back
        rect(d, 34, 76, 46, 98, SCALE_D)
        rect(d, 34, 96, 44, 112, SCALE_D)
        rect(d, 28, 110, 44, 116, SCALE_D)
        rect(d, 54, 76, 66, 98, SCALE)
        rect(d, 58, 96, 66, 116, SCALE)
        rect(d, 56, 116, 72, 126, SCALE)
        rect(d, 56, 124, 58, 127, CLAW)
        rect(d, 62, 124, 64, 127, CLAW)
        rect(d, 68, 124, 70, 127, CLAW)
    elif kind == "walk_b":
        rect(d, 52, 76, 64, 98, SCALE_D)
        rect(d, 54, 96, 64, 112, SCALE_D)
        rect(d, 50, 110, 66, 116, SCALE_D)
        rect(d, 36, 76, 48, 98, SCALE)
        rect(d, 38, 96, 48, 116, SCALE)
        rect(d, 34, 116, 52, 126, SCALE)
        rect(d, 34, 124, 36, 127, CLAW)
        rect(d, 40, 124, 42, 127, CLAW)
        rect(d, 46, 124, 48, 127, CLAW)
    elif kind == "kneel":
        # one knee on the ground, other foot flat
        rect(d, 34, 92, 46, 108, SCALE_D)
        rect(d, 36, 106, 46, 118, SCALE_D)
        rect(d, 32, 116, 48, 122, SCALE_D)
        rect(d, 50, 92, 62, 110, SCALE)
        rect(d, 52, 108, 62, 124, SCALE)
        rect(d, 48, 122, 66, 126, SCALE)
        rect(d, 48, 124, 50, 127, CLAW)
        rect(d, 56, 124, 58, 127, CLAW)
        rect(d, 62, 124, 64, 127, CLAW)
    elif kind == "crouch":
        # low crouch, feet planted wide
        rect(d, 32, 86, 46, 106, SCALE_D)
        rect(d, 34, 104, 46, 120, SCALE_D)
        rect(d, 28, 118, 46, 126, SCALE_D)
        rect(d, 54, 86, 66, 106, SCALE)
        rect(d, 56, 104, 66, 120, SCALE)
        rect(d, 54, 118, 72, 126, SCALE)
        rect(d, 54, 124, 56, 127, CLAW)
        rect(d, 62, 124, 64, 127, CLAW)
        rect(d, 68, 124, 70, 127, CLAW)
    else:  # stand
        rect(d, 36, 76, 48, 100, SCALE_D)
        rect(d, 38, 98, 48, 116, SCALE_D)
        rect(d, 34, 116, 50, 126, SCALE_D)
        rect(d, 52, 76, 64, 100, SCALE)
        rect(d, 54, 98, 64, 116, SCALE)
        rect(d, 50, 116, 68, 126, SCALE)
        rect(d, 50, 124, 52, 127, CLAW)
        rect(d, 58, 124, 60, 127, CLAW)
        rect(d, 64, 124, 66, 127, CLAW)


def draw_wings(d, kind, dy):
    """Folded wings on the back (behind the torso)."""
    if kind == "raised":
        poly(d, [(40, 38 + dy), (22, 4 + dy), (12, 24 + dy),
                 (24, 52 + dy), (40, 54 + dy)], WING)
        poly(d, [(40, 38 + dy), (22, 4 + dy), (18, 10 + dy),
                 (38, 42 + dy)], GOLD_D)
        poly(d, [(46, 44 + dy), (30, 16 + dy), (24, 34 + dy),
                 (32, 54 + dy), (46, 52 + dy)], WING_D)
    else:  # folded
        poly(d, [(40, 38 + dy), (18, 16 + dy), (12, 40 + dy),
                 (22, 58 + dy), (40, 56 + dy)], WING)
        poly(d, [(40, 38 + dy), (18, 16 + dy), (14, 22 + dy),
                 (38, 42 + dy)], GOLD_D)
        poly(d, [(44, 44 + dy), (26, 26 + dy), (22, 44 + dy),
                 (30, 58 + dy), (44, 56 + dy)], WING_D)


def draw_head(d, kind, lean, dy):
    """Big horned head. kind: normal / up / roar / laser."""
    L = lean
    y = dy
    if kind == "up":
        y -= 6
    elif kind == "roar":
        y -= 10
        L -= 4
    # horns, sweeping back
    poly(d, [(62 + L, 12 + y), (50 + L, 2 + y), (58 + L, 16 + y)], GOLD_D)
    rect(d, 48 + L, 0 + y, 52 + L, 4 + y, GOLD)
    poly(d, [(70 + L, 10 + y), (62 + L, 0 + y), (68 + L, 14 + y)], GOLD_D)
    rect(d, 60 + L, 0 + y, 64 + L, 3 + y, GOLD)
    # skull + snout
    rect(d, 56 + L, 10 + y, 86 + L, 32 + y, SCALE_D)
    rect(d, 58 + L, 12 + y, 84 + L, 30 + y, SCALE)
    rect(d, 58 + L, 12 + y, 84 + L, 16 + y, SCALE_L)   # brow ridge
    rect(d, 74 + L, 20 + y, 92 + L, 28 + y, SCALE)
    rect(d, 74 + L, 20 + y, 92 + L, 23 + y, SCALE_L)
    rect(d, 88 + L, 22 + y, 90 + L, 24 + y, DARK)      # nostril
    if kind == "up":
        # mouth open, fire glowing inside
        rect(d, 72 + L, 26 + y, 88 + L, 32 + y, MOUTH)
        rect(d, 76 + L, 28 + y, 84 + L, 31 + y, MOUTH_HOT)
        rect(d, 74 + L, 30 + y, 88 + L, 36 + y, SCALE_D)  # dropped jaw
    elif kind == "roar":
        # mouth wide open, head thrown back
        rect(d, 70 + L, 24 + y, 90 + L, 34 + y, MOUTH)
        rect(d, 74 + L, 27 + y, 86 + L, 32 + y, MOUTH_HOT)
        rect(d, 76 + L, 24 + y, 78 + L, 27 + y, WHITE)   # fangs
        rect(d, 84 + L, 24 + y, 86 + L, 27 + y, WHITE)
        rect(d, 72 + L, 32 + y, 90 + L, 38 + y, SCALE_D)  # dropped jaw
    else:
        # closed jaw, teeth showing
        rect(d, 74 + L, 28 + y, 88 + L, 32 + y, SCALE_D)
        rect(d, 76 + L, 28 + y, 78 + L, 30 + y, WHITE)
        rect(d, 82 + L, 28 + y, 84 + L, 30 + y, WHITE)
    # eye
    if kind == "laser":
        # blazing eyes + violet glow halo
        rect(d, 62 + L, 12 + y, 80 + L, 22 + y, EYE_V)
        rect(d, 64 + L, 14 + y, 78 + L, 20 + y, EYE)
        rect(d, 66 + L, 15 + y, 70 + L, 17 + y, WHITE)
        rect(d, 60 + L, 10 + y, 62 + L, 12 + y, EYE_V)   # sparks
        rect(d, 82 + L, 8 + y, 84 + L, 10 + y, EYE_V)
        rect(d, 84 + L, 24 + y, 86 + L, 26 + y, EYE_V)
    else:
        rect(d, 66 + L, 16 + y, 76 + L, 20 + y, EYE)
        rect(d, 68 + L, 16 + y, 70 + L, 18 + y, WHITE)


def draw_beast(d, legs="stand", head="normal", tail="rest",
               wings="folded", lean=0, dy=0, arm="rest"):
    """Shared beast. dy drops the torso/head (kneel/crouch)."""
    L = lean
    draw_tail(d, tail)
    # far arm, mostly hidden behind the torso
    rect(d, 34 + L, 46 + dy, 42 + L, 60 + dy, SCALE_D)
    draw_wings(d, wings, dy)
    # torso: bulky, gold belly plates
    rect(d, 30 + L, 34 + dy, 68 + L, 82 + dy, SCALE_D)
    rect(d, 32 + L, 36 + dy, 66 + L, 80 + dy, SCALE)
    rect(d, 34 + L, 38 + dy, 64 + L, 52 + dy, SCALE_L)
    rect(d, 36 + L, 58 + dy, 64 + L, 62 + dy, GOLD_D)
    rect(d, 36 + L, 58 + dy, 64 + L, 59 + dy, GOLD)
    rect(d, 36 + L, 64 + dy, 64 + L, 68 + dy, GOLD_D)
    rect(d, 36 + L, 64 + dy, 64 + L, 65 + dy, GOLD)
    rect(d, 36 + L, 70 + dy, 64 + L, 74 + dy, GOLD_D)
    rect(d, 36 + L, 70 + dy, 64 + L, 71 + dy, GOLD)
    # back spikes
    poly(d, [(32 + L, 36 + dy), (24 + L, 42 + dy), (32 + L, 46 + dy)], GOLD_D)
    poly(d, [(32 + L, 48 + dy), (24 + L, 54 + dy), (32 + L, 58 + dy)], GOLD_D)
    poly(d, [(32 + L, 60 + dy), (26 + L, 66 + dy), (32 + L, 68 + dy)], GOLD_D)
    # near arm
    if arm == "extended":
        # claw reaching forward
        rect(d, 64 + L, 44 + dy, 84 + L, 50 + dy, SCALE)
        poly(d, [(84 + L, 44 + dy), (92 + L, 46 + dy), (86 + L, 52 + dy)], CLAW)
        rect(d, 64 + L, 50 + dy, 70 + L, 62 + dy, SCALE_D)
    else:
        rect(d, 62 + L, 44 + dy, 70 + L, 62 + dy, SCALE)
        rect(d, 68 + L, 62 + dy, 70 + L, 66 + dy, CLAW)
        rect(d, 64 + L, 62 + dy, 66 + L, 66 + dy, CLAW)
    draw_head(d, head, L, dy)
    draw_legs(d, legs)


def pose(legs="stand", head="normal", tail="rest", wings="folded",
         lean=0, dy=0, arm="rest"):
    img, d = new(96, 128)
    draw_beast(d, legs, head, tail, wings, lean, dy, arm)
    return img


def save(img, name):
    img.save(os.path.join(SPR, name))
    print("wrote", name)


def main():
    os.makedirs(SPR, exist_ok=True)
    save(pose(), "gatekeeper_idle.png")
    save(pose("walk_a", lean=1), "gatekeeper_walk_a.png")
    save(pose("walk_b", lean=-1), "gatekeeper_walk_b.png")
    # windup: rearing up, mouth open, wings raised (fire breath telegraph)
    save(pose("stand", "up", "rest", "raised", lean=-3),
         "gatekeeper_windup.png")
    # strike: lunging forward, claw out (triple slash)
    save(pose("stand", "normal", "rest", "folded", lean=5, arm="extended"),
         "gatekeeper_strike.png")
    save(pose("stand", "normal", "rest", "folded", lean=-6),
         "gatekeeper_hurt.png")
    save(pose("kneel", "normal", "rest", "folded", dy=14),
         "gatekeeper_kneel.png")
    # summon: head thrown back, roaring, wings raised
    save(pose("stand", "roar", "rest", "raised", lean=-2),
         "gatekeeper_summon.png")
    # beam: head forward, eyes blazing (eye-laser telegraph / fire)
    save(pose("stand", "laser", "rest", "folded", lean=3),
         "gatekeeper_beam.png")
    # crouch: coiled low, tail raised high (tail-swipe telegraph)
    save(pose("crouch", "normal", "raised", "folded", dy=10),
         "gatekeeper_crouch.png")
    # tail: tail sweeping forward across the front (tail swipe hit)
    save(pose("stand", "normal", "sweep", "folded", lean=6, arm="extended"),
         "gatekeeper_tail.png")

    # Laser bolt (32x10): red-violet capsule, white-hot core.
    img, d = new(32, 10)
    d.ellipse([0, 0, 9, 9], fill=(190, 60, 255, 255))
    d.ellipse([22, 0, 31, 9], fill=(190, 60, 255, 255))
    rect(d, 4, 0, 27, 9, (190, 60, 255, 255))
    d.ellipse([2, 2, 9, 7], fill=(255, 70, 170, 255))
    d.ellipse([22, 2, 29, 7], fill=(255, 70, 170, 255))
    rect(d, 5, 2, 26, 7, (255, 70, 170, 255))
    rect(d, 3, 4, 28, 5, (255, 255, 255, 255))
    save(img, "laser.png")

    # Fireball (20x20): orange flame, yellow core, hot top flicker.
    img, d = new(20, 20)
    d.ellipse([2, 4, 17, 19], fill=(255, 110, 20, 255))
    poly(d, [(8, 6), (10, 0), (12, 6)], (255, 110, 20, 255))
    d.ellipse([5, 7, 14, 16], fill=(255, 170, 50, 255))
    d.ellipse([7, 9, 12, 14], fill=(255, 230, 130, 255))
    save(img, "fireball.png")

    # Dropped sword (16x64): blade + gold guard + grip (scene rotates it).
    img, d = new(16, 64)
    rect(d, 6, 0, 9, 44, GREY)
    rect(d, 6, 0, 7, 44, WHITE)
    rect(d, 3, 44, 12, 48, GOLD)
    rect(d, 6, 48, 9, 58, SCALE_D)
    rect(d, 5, 58, 10, 62, GOLD_D)
    save(img, "gatekeeper_sword.png")

    # Landing marker (96x16): kept for the scene node.
    img, d = new(96, 16)
    for x in range(8, 88, 8):
        d.ellipse([x, 2, x + 5, 13], outline=RED, width=2)
    d.ellipse([4, 2, 91, 13], outline=(255, 120, 60, 255), width=1)
    save(img, "gatekeeper_marker.png")


if __name__ == "__main__":
    main()
