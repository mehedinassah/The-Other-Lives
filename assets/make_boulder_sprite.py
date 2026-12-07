#!/usr/bin/env python3
"""Draw the boulder placeholder sprite for The Other Lives.

Boulder: a round stone, ~40px across on a 48x48 canvas, so a jump
clears it. Hard-edged greys with asymmetric cracks and speckles, so
the rolling rotation is visible. Same code-generated placeholder
approach as the other make_*_sprites.py generators.
"""
from PIL import Image, ImageDraw
import os

OUT = os.path.join(os.path.dirname(__file__), "sprites", "hazards")
os.makedirs(OUT, exist_ok=True)

DARK = (28, 26, 36, 255)
GREY = (128, 128, 138, 255)
DGREY = (96, 96, 108, 255)
LGREY = (172, 174, 184, 255)
HL = (205, 207, 216, 255)
CRACK = (64, 64, 74, 255)

img = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
d = ImageDraw.Draw(img)

# Main stone: dark outline, mid grey body.
d.ellipse([3, 3, 44, 44], fill=DARK)
d.ellipse([5, 5, 42, 42], fill=GREY)
# Lighter top-left face (light catches the upper left).
d.ellipse([7, 7, 36, 30], fill=LGREY)
d.ellipse([9, 8, 26, 22], fill=HL)
# Darker bottom-right shading.
d.ellipse([22, 24, 42, 42], fill=DGREY)
d.ellipse([28, 28, 42, 42], fill=(84, 84, 96, 255))

# Asymmetric cracks and speckles, so the spin reads when it rolls.
d.line([14, 14, 20, 22, 18, 30], fill=CRACK, width=2)
d.line([30, 12, 34, 18, 32, 24], fill=CRACK, width=2)
d.line([12, 32, 18, 36], fill=CRACK, width=2)
d.rectangle([32, 30, 35, 33], fill=CRACK)
d.rectangle([10, 24, 12, 26], fill=CRACK)
d.rectangle([36, 20, 38, 22], fill=DGREY)
d.rectangle([24, 10, 26, 12], fill=HL)

img.save(os.path.join(OUT, "boulder.png"))
print("wrote", os.path.join(OUT, "boulder.png"))
