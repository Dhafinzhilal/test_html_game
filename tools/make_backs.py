"""Make the paper backs: the filled silhouette of line drawings, so nothing shows through them.

python tools/make_backs.py
"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "source", "asset")
# drawing, output, widest gap in the outline (pixels), lines that close bigger gaps
BACKS = [
    ("character/body.png", "character/back/body.png", 3, [(113, 45, 137, 47), (62, 254, 190, 254)]),
    ("character/hands.png", "character/back/hands.png", 2, []),
    ("character/sign_text.png", "character/back/sign_text.png", 2, []),
    ("ui/burst.png", "ui/burst_back.png", 3, []),
]


def grow(mask, radius):
    image = Image.fromarray(np.where(mask, 255, 0).astype(np.uint8))
    return np.asarray(image.filter(ImageFilter.MaxFilter(radius * 2 + 1))) > 0


for drawing, output, gap, bridges in BACKS:
    outline = Image.open(os.path.join(ROOT, drawing)).convert("RGBA").getchannel("A")
    for line in bridges:
        ImageDraw.Draw(outline).line(line, 255, 2)
    alpha = np.asarray(outline)
    margin = gap * 2 + 2
    ink = np.pad(alpha > 90, margin)
    flood = Image.fromarray(np.where(grow(ink, gap), 0, 255).astype(np.uint8)).copy()
    ImageDraw.floodfill(flood, (0, 0), 128)
    back = ~grow(np.asarray(flood) == 128, gap) | ink
    back = back[margin:-margin, margin:-margin]
    path = os.path.join(ROOT, output)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    picture = Image.new("RGBA", back.shape[::-1], (255, 255, 255, 0))
    picture.putalpha(Image.fromarray(np.where(back, 255, 0).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.6)))
    picture.save(path, optimize=True)
    print(output, os.path.getsize(path))
