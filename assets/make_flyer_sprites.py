#!/usr/bin/env python3
"""Gloomwing flyer sprite set (TEMPORARY PLACEHOLDER ART).

A dark, bat-like flying creature ("gloomwing") that drops eggs, plus the
egg and the sticky puddle it leaves behind. Same placeholder approach as
make_swordsman_sprites.py: PIL-drawn pixel art, proper art can replace
these later with the same filenames.

- flyer.png: 32x32, wings up (dark navy body, pale highlights, red eyes)
- flyer_wings_down.png: 32x32, wings down
- egg.png: 16x16, small dark egg with pale speckles
- puddle.png: 48x16, dark sticky patch
"""
from PIL import Image, ImageDraw
import os

BASE = os.path.dirname(__file__)
SPR = os.path.join("sprites", "enemies")
OUT = os.path.join(BASE, SPR)
os.makedirs(OUT, exist_ok=True)

DARK = (22, 22, 44, 255)        # body outline / darkest
BODY = (48, 52, 86, 255)        # body
WING = (36, 38, 66, 255)        # wings
WING_EDGE = (74, 80, 122, 255)  # wing membrane edge
PALE = (198, 206, 232, 255)     # pale highlights
EYE = (214, 48, 48, 255)        # red eyes
EGG_DARK = (58, 50, 78, 255)
EGG_MID = (84, 74, 108, 255)
PUDDLE = (30, 24, 48, 255)
PUDDLE_GLOSS = (96, 84, 130, 255)


def rect(d, x0, y0, x1, y1, color):
    d.rectangle([x0, y0, x1, y1], fill=color)


def new(w, h):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def draw_flyer(wings_up: bool):
    img, d = new(32, 32)
    if wings_up:
        # Wings raised: tall triangles sweeping up and out.
        # Left wing.
        d.polygon([(14, 14), (2, 2), (4, 12), (8, 16)], fill=WING)
        d.polygon([(14, 14), (2, 2), (4, 12)], fill=WING_EDGE)
        # Right wing.
        d.polygon([(18, 14), (30, 2), (28, 12), (24, 16)], fill=WING)
        d.polygon([(18, 14), (30, 2), (28, 12)], fill=WING_EDGE)
        # Wing tips, pale.
        rect(d, 2, 2, 3, 3, PALE)
        rect(d, 28, 2, 29, 3, PALE)
    else:
        # Wings lowered: sweeping down and out.
        d.polygon([(14, 14), (2, 26), (5, 16), (9, 14)], fill=WING)
        d.polygon([(14, 14), (2, 26), (5, 16)], fill=WING_EDGE)
        d.polygon([(18, 14), (30, 26), (27, 16), (23, 14)], fill=WING)
        d.polygon([(18, 14), (30, 26), (27, 16)], fill=WING_EDGE)
        rect(d, 2, 25, 3, 26, PALE)
        rect(d, 28, 25, 29, 26, PALE)
    # Ears (horned silhouette).
    d.polygon([(12, 10), (11, 4), (14, 8)], fill=DARK)
    d.polygon([(20, 10), (21, 4), (18, 8)], fill=DARK)
    # Body: dark outline, lighter belly.
    rect(d, 11, 8, 20, 22, DARK)
    rect(d, 12, 9, 19, 21, BODY)
    rect(d, 13, 13, 18, 21, WING_EDGE)
    # Head.
    rect(d, 11, 8, 20, 14, DARK)
    rect(d, 12, 9, 19, 13, BODY)
    # Pale brow highlight.
    rect(d, 12, 9, 19, 10, PALE)
    # Red eyes.
    rect(d, 13, 11, 14, 12, EYE)
    rect(d, 17, 11, 18, 12, EYE)
    # Fangs.
    rect(d, 14, 14, 15, 16, PALE)
    rect(d, 16, 14, 17, 16, PALE)
    # Feet / claws.
    rect(d, 13, 22, 14, 25, DARK)
    rect(d, 17, 22, 18, 25, DARK)
    return img


def draw_egg():
    img, d = new(16, 16)
    # Egg silhouette: wider at the bottom, narrow at the top.
    d.polygon([(6, 1), (10, 1), (12, 5), (13, 9), (12, 13), (9, 15), (7, 15), (4, 13), (3, 9), (4, 5)], fill=EGG_DARK)
    d.polygon([(7, 2), (9, 2), (11, 5), (11, 10), (9, 13), (7, 13), (5, 10), (5, 5)], fill=EGG_MID)
    # Pale speckles.
    rect(d, 6, 5, 6, 5, PALE)
    rect(d, 9, 8, 9, 8, PALE)
    rect(d, 7, 11, 7, 11, PALE)
    rect(d, 10, 4, 10, 4, PALE)
    return img


def draw_puddle():
    img, d = new(48, 16)
    # Irregular dark sticky patch, wider than tall.
    d.ellipse([2, 6, 46, 14], fill=PUDDLE)
    d.ellipse([8, 4, 30, 10], fill=PUDDLE)
    d.ellipse([26, 5, 42, 12], fill=PUDDLE)
    # Glossy highlights: a couple of pale glints so it reads as wet/sticky.
    rect(d, 12, 7, 16, 8, PUDDLE_GLOSS)
    rect(d, 30, 8, 33, 9, PUDDLE_GLOSS)
    rect(d, 20, 10, 22, 10, PUDDLE_GLOSS)
    return img


if __name__ == "__main__":
    draw_flyer(True).save(os.path.join(OUT, "flyer.png"))
    draw_flyer(False).save(os.path.join(OUT, "flyer_wings_down.png"))
    draw_egg().save(os.path.join(OUT, "egg.png"))
    draw_puddle().save(os.path.join(OUT, "puddle.png"))
    print("wrote flyer.png, flyer_wings_down.png, egg.png, puddle.png to", OUT)
