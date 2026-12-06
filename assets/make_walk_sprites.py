#!/usr/bin/env python3
"""Walk frames for player and enemy.
Takes the idle sprite, clears the leg area (y 36-47), and redraws
the legs in two alternating running poses. Facing right in all frames;
Godot flips the sprite when the character faces left.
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

def make_walk(src, dst_a, dst_b, leg_color):
    base = Image.open(os.path.join(SPR, src)).convert("RGBA")
    # Walk A: back leg raised / behind, front leg forward and straight.
    for dst, legs in [
        (dst_a, [
            # (leg x0,x1,y0,y1, boot x0,x1,y0,y1)
            (6, 11, 38, 44, 5, 12, 44, 47),   # back leg, raised
            (19, 24, 36, 43, 18, 25, 43, 46), # front leg, forward
        ]),
        (dst_b, [
            (12, 17, 36, 43, 11, 18, 43, 46), # front leg, forward
            (18, 23, 38, 44, 17, 24, 44, 47), # back leg, raised
        ]),
    ]:
        img = base.copy()
        d = ImageDraw.Draw(img)
        # Clear the whole leg area first.
        d.rectangle([0, 36, 31, 47], fill=(0, 0, 0, 0))
        for (lx0, lx1, ly0, ly1, bx0, bx1, by0, by1) in legs:
            rect(d, lx0, ly0, lx1, ly1, leg_color)
            rect(d, lx0, ly0, lx1, ly0 + 1, DARK)
            rect(d, bx0, by0, bx1, by1, BLACK)
        img.save(os.path.join(SPR, dst))
        print(" ", dst)

print("walk frames:")
make_walk("player.png", "player_walk_a.png", "player_walk_b.png", DBLUE)
make_walk("enemy.png", "enemy_walk_a.png", "enemy_walk_b.png", DRED)
