"""Cut the single drawings out of the transparent Procreate sheets.

Every drawing gets three files: name.png (the drawing), mask/name.png (red: outline,
green: fill, blue: detail, black: outside) and name.tres (its colors, never overwritten).

python tools/cut_art.py <folder with the sheets>
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "source", "asset")
GAME = "story_group/tutorial/microgame/"
ICON = "ui/icon/"
PAPER = 0.6
PAD = 4
RING = 5
# pencil lines are pure black, dark shading is not
BLACK = 0.05
LINE_GROW = 1

# drawings with dark shading: only the edge counts as outline
RING_ONLY = {"star", "circle", "square", "triangle", "card", "cloud_1", "cloud_2", "cloud_3", "cloud_4", "cloud_5"}
COLORED = {"tree", "banana", "apple", "melon"}
# part of the picture that becomes the detail area (left, top, right, bottom)
DETAIL = {
    "flower_1": (0.34, 0.43, 0.62, 0.61),
    "polaroid": (0.12, 0.08, 0.88, 0.5),
    "settings": (0.33, 0.3, 0.68, 0.68),
    "trash": (0.0, 0.0, 1.0, 0.4),
    "leaderboard": (0.0, 0.0, 1.0, 0.42),
    "apple": (0.0, 0.0, 1.0, 0.3),
    "melon": (0.0, 0.0, 1.0, 0.19),
}
ROUND = {"flower_1", "settings"}
# or everything that is more red than green by this factor
DETAIL_RED = {"tree": 1.0, "banana": 1.25}
FILL = {
    "star": (0.99, 0.86, 0.4),
    "circle": (0.95, 0.55, 0.65),
    "square": (0.55, 0.82, 0.5),
    "triangle": (0.5, 0.75, 0.95),
    "card": (1.0, 0.85, 0.72),
    "polaroid": (1.0, 1.0, 1.0),
}
ART = """[gd_resource type="AtlasTexture" script_class="MaskedArt" load_steps=4 format=3]

[ext_resource type="Script" path="res://script/global/masked_art.gd" id="1_script"]
[ext_resource type="Texture2D" path="res://source/asset/{name}.png" id="2_art"]
[ext_resource type="Texture2D" path="res://source/asset/{mask}.png" id="3_mask"]

[resource]
script = ExtResource("1_script")
mask = ExtResource("3_mask")
{colors}atlas = ExtResource("2_art")
"""

# sheet, box, output, filled: True has an inside that nothing shows through, False is only lines
PIECES = [
    ("Untitled_Artwork.png", None, GAME + "polaroid", True),
    ("Untitled_Artwork_1.png", (20, 40, 78, 78), ICON + "arrow_up", True),
    ("Untitled_Artwork_1.png", (98, 28, 170, 104), ICON + "settings", True),
    ("Untitled_Artwork_1.png", (186, 40, 240, 104), ICON + "trash", True),
    ("Untitled_Artwork_1.png", (5, 98, 70, 166), ICON + "music", False),
    ("Untitled_Artwork_1.png", (104, 115, 166, 190), ICON + "enter", False),
    ("Untitled_Artwork_1.png", (167, 115, 236, 192), ICON + "exit", False),
    ("Untitled_Artwork_1.png", (18, 166, 108, 248), ICON + "leaderboard", True),
    ("Untitled_Artwork_2.png", (24, 46, 88, 114), GAME + "photo_corner", False),
    ("Untitled_Artwork_2.png", (110, 76, 178, 136), GAME + "camera", True),
    ("Untitled_Artwork_2.png", (20, 144, 80, 204), GAME + "photo_point", False),
    ("Untitled_Artwork_3.png", (2, 4, 120, 108), GAME + "flower_1", True),
    ("Untitled_Artwork_3.png", (146, 14, 240, 114), GAME + "flower_2", True),
    ("Untitled_Artwork_3.png", (52, 116, 116, 222), GAME + "flower_3", True),
    ("Untitled_Artwork_4.png", None, GAME + "tree", True),
    ("Untitled_Artwork_5.png", (12, 14, 137, 196), GAME + "card", True),
    ("Untitled_Artwork_5.png", (152, 4, 250, 36), GAME + "banana", True),
    ("Untitled_Artwork_5.png", (146, 48, 240, 142), GAME + "apple", True),
    ("Untitled_Artwork_5.png", (146, 142, 246, 246), GAME + "melon", True),
    ("Untitled_Artwork_6.png", (8, 4, 110, 100), GAME + "cloud_1", True),
    ("Untitled_Artwork_6.png", (116, 2, 256, 120), GAME + "cloud_2", True),
    ("Untitled_Artwork_6.png", (24, 100, 96, 156), GAME + "cloud_3", True),
    ("Untitled_Artwork_6.png", (114, 120, 226, 157), GAME + "cloud_4", True),
    ("Untitled_Artwork_6.png", (0, 158, 256, 252), GAME + "cloud_5", True),
    ("Untitled_Artwork_7.png", (4, 12, 128, 134), GAME + "star", True),
    ("Untitled_Artwork_7.png", (130, 18, 252, 140), GAME + "circle", True),
    ("Untitled_Artwork_7.png", (14, 140, 124, 240), GAME + "square", True),
    ("Untitled_Artwork_7.png", (128, 144, 248, 246), GAME + "triangle", True),
    ("Untitled_Artwork_13.png", None, GAME + "noodle_bowl", None),
]


def grow(mask):
    out = mask.copy()
    out[1:] |= mask[:-1]
    out[:-1] |= mask[1:]
    out[:, 1:] |= mask[:, :-1]
    out[:, :-1] |= mask[:, 1:]
    return out


def outside(ink):
    solid = np.pad(grow(ink > 1.0 - PAPER), 1)
    flood = Image.fromarray(np.where(solid, 0, 255).astype(np.uint8)).copy()
    ImageDraw.floodfill(flood, (0, 0), 128)
    return grow(np.asarray(flood) == 128)[1:-1, 1:-1]


def on_white(image):
    pixels = np.asarray(image).astype(np.float32) / 255.0
    return pixels[..., :3] * pixels[..., 3:] + 1.0 - pixels[..., 3:]


def trim(image):
    box = image.getchannel("A").point(lambda a: 255 if a > 40 else 0).getbbox()
    image = image.crop(box)
    framed = Image.new("RGBA", (image.width + PAD * 2, image.height + PAD * 2), (255, 255, 255, 0))
    framed.paste(image, (PAD, PAD))
    return framed


def make_mask(image, key, filled):
    pixels = on_white(image)
    light = pixels.max(axis=2)
    solid = ~outside(1.0 - pixels.min(axis=2)) if filled else np.zeros(light.shape, bool)
    dark = Image.fromarray((np.where(solid, light, 0.0) * 255.0).astype(np.uint8)).filter(ImageFilter.MedianFilter(3))
    outline = np.clip((0.3 - np.asarray(dark) / 255.0) / 0.12, 0.0, 1.0)
    if key in RING_ONLY:
        ring = ~solid
        for _ in range(RING):
            ring = grow(ring)
        outline = np.where(ring, outline, 0.0)
    else:
        black = Image.fromarray(np.where(solid & (light > BLACK), 0, 255).astype(np.uint8)).filter(ImageFilter.BoxBlur(1))
        line = np.asarray(black) > 150
        for _ in range(LINE_GROW):
            line = grow(line)
        outline = np.where(line, outline, 0.0)
    if key in COLORED:
        outline[:] = 0.0
    detail = np.zeros(outline.shape, np.float32)
    if key in DETAIL:
        y, x = np.mgrid[0.0:1.0:outline.shape[0] * 1j, 0.0:1.0:outline.shape[1] * 1j]
        left, top, right, bottom = DETAIL[key]
        x, y = abs(2.0 * x - left - right) / (right - left), abs(2.0 * y - top - bottom) / (bottom - top)
        detail[(np.hypot(x, y) if key in ROUND else np.maximum(x, y)) <= 1.0] = 1.0
    if key == "apple":
        detail[pixels[..., 1] < pixels[..., 0] * 0.45] = 0.0
    if key in DETAIL_RED:
        detail[pixels[..., 0] > pixels[..., 1] * DETAIL_RED[key] + 0.02] = 1.0
    mask = np.dstack([outline, (1.0 - outline) * (1.0 - detail), (1.0 - outline) * detail]) * solid[..., None]
    return Image.fromarray((mask * 255.0).round().astype(np.uint8), "RGB")


def write_art(name, mask, key):
    path = os.path.join(ROOT, name + ".tres")
    if os.path.exists(path):
        return
    colors = "fill_color = Color(%s, %s, %s, 1)\n" % FILL[key] if key in FILL else ""
    colors += "colored = true\n" if key in COLORED else ""
    with open(path, "w", encoding="utf-8", newline="\n") as file:
        file.write(ART.format(name=name, mask=mask, colors=colors))


for sheet, box, name, filled in PIECES:
    path = os.path.join(ROOT, name + ".png")
    folder, key = os.path.split(name)
    os.makedirs(os.path.join(ROOT, folder, "mask"), exist_ok=True)
    source = Image.open(os.path.join(sys.argv[1], sheet)).convert("RGBA")
    piece = trim(source.crop(box) if box else source)
    piece.save(path, optimize=True)
    if filled is not None:
        mask = folder + "/mask/" + key
        make_mask(piece, key, filled).save(os.path.join(ROOT, mask + ".png"), optimize=True)
        write_art(name, mask, key)
    print(name, piece.size, os.path.getsize(path))
