#!/usr/bin/env python3
"""Step 12 - Gatekeeper boss sprite set (TEMPORARY PLACEHOLDER ART).

A tall armoured figure, 64x96: dark steel plate with gold trim, a
horned helm, and a glowing blue visor. He reads as a bigger, heavier
swordsman - the same palette family as the hero and the swordsman, but
a distinct, larger silhouette.

Poses: idle, walk_a, walk_b, windup, strike, hurt, kneel (phase change
+ defeat), summon (hand raised), beam (arm out, blue glow), crouch
(leaping-slam telegraph). Plus a dropped sword (16x64) and a floor
landing marker (96x16) for the Leaping Slam.
"""
from PIL import Image, ImageDraw
import os

BASE = os.path.dirname(__file__)
SPR = os.path.join(BASE, "sprites")

STEEL = (58, 64, 84, 255)      # dark steel plate
STEEL_L = (96, 104, 128, 255)  # plate highlight
STEEL_D = (34, 38, 52, 255)    # plate shadow
GOLD = (242, 194, 48, 255)
GOLD_D = (170, 120, 30, 255)
BLUE = (90, 160, 255, 255)     # glowing blue visor / beam
BLUE_D = (40, 80, 180, 255)
RED = (178, 40, 40, 255)
BLACK = (16, 16, 24, 255)
WHITE = (255, 255, 255, 255)
GREY = (200, 208, 216, 255)


def rect(d, x0, y0, x1, y1, color):
    d.rectangle([x0, y0, x1, y1], fill=color)


def new(w, h):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def draw_body(d, legs="stand", arm="rest", torso_lean=0):
    """Shared body. legs: stand/walk_a/walk_b/crouch/kneel.
    arm: rest/raised/up/out. torso_lean shifts the torso/head by px."""
    L = torso_lean
    # --- legs / greaves ---
    if legs == "crouch":
        # deep crouch: knees bent, body low
        rect(d, 20 + L, 66, 30 + L, 88, STEEL_D)
        rect(d, 34 + L, 66, 44 + L, 88, STEEL_D)
        rect(d, 18 + L, 88, 32 + L, 93, BLACK)
        rect(d, 32 + L, 88, 46 + L, 93, BLACK)
    elif legs == "kneel":
        # one knee on the ground
        rect(d, 22 + L, 64, 32 + L, 84, STEEL_D)
        rect(d, 34 + L, 78, 44 + L, 93, STEEL_D)
        rect(d, 20 + L, 88, 34 + L, 93, BLACK)
        rect(d, 34 + L, 90, 46 + L, 93, BLACK)
    elif legs == "walk_a":
        rect(d, 18 + L, 62, 28 + L, 88, STEEL_D)
        rect(d, 36 + L, 62, 46 + L, 84, STEEL_D)
        rect(d, 14 + L, 88, 28 + L, 93, BLACK)
        rect(d, 36 + L, 84, 48 + L, 89, BLACK)
    elif legs == "walk_b":
        rect(d, 18 + L, 62, 28 + L, 84, STEEL_D)
        rect(d, 36 + L, 62, 46 + L, 88, STEEL_D)
        rect(d, 16 + L, 84, 28 + L, 89, BLACK)
        rect(d, 36 + L, 88, 50 + L, 93, BLACK)
    else:  # stand
        rect(d, 20 + L, 62, 30 + L, 88, STEEL_D)
        rect(d, 34 + L, 62, 44 + L, 88, STEEL_D)
        rect(d, 18 + L, 88, 32 + L, 93, BLACK)
        rect(d, 32 + L, 88, 46 + L, 93, BLACK)
    # gold knee trim
    rect(d, 20 + L, 62, 30 + L, 64, GOLD_D)
    rect(d, 34 + L, 62, 44 + L, 64, GOLD_D)
    # --- torso: broad plate, gold trim ---
    rect(d, 14 + L, 34, 50 + L, 64, STEEL_D)
    rect(d, 16 + L, 36, 48 + L, 62, STEEL)
    rect(d, 16 + L, 36, 48 + L, 40, STEEL_L)
    rect(d, 16 + L, 50, 48 + L, 52, GOLD_D)   # belt band
    rect(d, 30 + L, 50, 34 + L, 52, GOLD)     # belt buckle
    rect(d, 30 + L, 36, 34 + L, 48, GOLD)     # chest emblem (vertical)
    rect(d, 28 + L, 42, 36 + L, 44, GOLD)
    # --- pauldrons ---
    rect(d, 8 + L, 32, 18 + L, 42, STEEL_D)
    rect(d, 10 + L, 30, 18 + L, 36, STEEL_L)
    rect(d, 10 + L, 30, 18 + L, 32, GOLD)
    rect(d, 46 + L, 32, 56 + L, 42, STEEL_D)
    rect(d, 46 + L, 30, 54 + L, 36, STEEL_L)
    rect(d, 46 + L, 30, 54 + L, 32, GOLD)
    # --- helm: horned, glowing blue visor ---
    rect(d, 22 + L, 8, 42 + L, 30, STEEL_D)
    rect(d, 24 + L, 10, 40 + L, 28, STEEL)
    rect(d, 24 + L, 10, 40 + L, 13, STEEL_L)
    rect(d, 24 + L, 18, 40 + L, 22, BLUE)     # visor slit
    rect(d, 24 + L, 18, 40 + L, 19, WHITE)    # visor glint
    rect(d, 26 + L, 26, 38 + L, 28, GOLD_D)   # helm trim
    # horns
    rect(d, 14 + L, 6, 22 + L, 10, GOLD_D)
    rect(d, 12 + L, 4, 16 + L, 8, GOLD)
    rect(d, 42 + L, 6, 50 + L, 10, GOLD_D)
    rect(d, 48 + L, 4, 52 + L, 8, GOLD)
    # --- arms / sword ---
    if arm == "rest":
        # right arm down, greatsword point-down at his side
        rect(d, 50 + L, 40, 56 + L, 56, STEEL)
        rect(d, 50 + L, 56, 56 + L, 60, STEEL_D)
        rect(d, 52 + L, 60, 60 + L, 62, GOLD)  # guard
        rect(d, 54 + L, 62, 58 + L, 92, GREY)  # blade
        rect(d, 54 + L, 62, 55 + L, 92, WHITE)
        rect(d, 8 + L, 40, 14 + L, 56, STEEL)  # left arm
        rect(d, 8 + L, 56, 14 + L, 60, STEEL_D)
    elif arm == "windup":
        # sword raised high behind his head
        rect(d, 50 + L, 40, 56 + L, 50, STEEL)
        rect(d, 52 + L, 46, 58 + L, 52, STEEL_D)
        rect(d, 46 + L, 2, 56 + L, 8, GREY)    # blade up
        rect(d, 46 + L, 2, 48 + L, 8, WHITE)
        rect(d, 48 + L, 8, 54 + L, 10, GOLD)   # guard
        rect(d, 50 + L, 10, 54 + L, 22, STEEL_D)  # grip + hand
        rect(d, 8 + L, 40, 14 + L, 56, STEEL)
        rect(d, 8 + L, 56, 14 + L, 60, STEEL_D)
    elif arm == "strike":
        # sword swung forward, horizontal
        rect(d, 50 + L, 40, 60 + L, 46, STEEL)
        rect(d, 58 + L, 40, 62 + L, 44, STEEL_D)
        rect(d, 58 + L, 42, 60 + L, 46, GOLD)
        rect(d, 58 + L, 40, 63, 46, GREY)      # blade out to the right
        rect(d, 58 + L, 40, 63, 41, WHITE)
        rect(d, 8 + L, 40, 14 + L, 56, STEEL)
        rect(d, 8 + L, 56, 14 + L, 60, STEEL_D)
    elif arm == "raised":
        # right hand raised, palm glowing (summon)
        rect(d, 50 + L, 24, 56 + L, 42, STEEL)
        rect(d, 50 + L, 20, 56 + L, 26, STEEL_D)
        rect(d, 48 + L, 12, 58 + L, 20, BLUE)  # glowing palm
        rect(d, 50 + L, 18, 56 + L, 22, WHITE)
        rect(d, 8 + L, 40, 14 + L, 56, STEEL)
        rect(d, 8 + L, 56, 14 + L, 60, STEEL_D)
    elif arm == "out":
        # right arm out level, blue glow at the hand (beam)
        rect(d, 50 + L, 40, 62 + L, 46, STEEL)
        rect(d, 60 + L, 40, 63, 46, BLUE)
        rect(d, 60 + L, 41, 63, 43, WHITE)
        rect(d, 8 + L, 40, 14 + L, 56, STEEL)
        rect(d, 8 + L, 56, 14 + L, 60, STEEL_D)


def pose(legs="stand", arm="rest", lean=0):
    img, d = new(64, 96)
    draw_body(d, legs, arm, lean)
    return img


def save(img, name):
    img.save(os.path.join(SPR, name))
    print("wrote", name)


def main():
    os.makedirs(SPR, exist_ok=True)
    save(pose(), "gatekeeper_idle.png")
    save(pose("walk_a", "rest"), "gatekeeper_walk_a.png")
    save(pose("walk_b", "rest"), "gatekeeper_walk_b.png")
    save(pose("stand", "windup"), "gatekeeper_windup.png")
    save(pose("stand", "strike", lean=2), "gatekeeper_strike.png")
    save(pose("stand", "rest", lean=-4), "gatekeeper_hurt.png")
    save(pose("kneel", "rest"), "gatekeeper_kneel.png")
    save(pose("stand", "raised"), "gatekeeper_summon.png")
    save(pose("stand", "out", lean=2), "gatekeeper_beam.png")
    save(pose("crouch", "rest"), "gatekeeper_crouch.png")

    # Dropped sword (16x64): blade + gold guard + grip, lying flat look
    # comes from rotating this in the scene.
    img, d = new(16, 64)
    rect(d, 6, 0, 9, 44, GREY)
    rect(d, 6, 0, 7, 44, WHITE)
    rect(d, 3, 44, 12, 48, GOLD)
    rect(d, 6, 48, 9, 58, STEEL_D)
    rect(d, 5, 58, 10, 62, GOLD_D)
    save(img, "gatekeeper_sword.png")

    # Landing marker (96x16): red-orange dashed ellipse on the floor.
    img, d = new(96, 16)
    for x in range(8, 88, 8):
        d.ellipse([x, 2, x + 5, 13], outline=RED, width=2)
    d.ellipse([4, 2, 91, 13], outline=(255, 120, 60, 255), width=1)
    save(img, "gatekeeper_marker.png")


if __name__ == "__main__":
    main()
