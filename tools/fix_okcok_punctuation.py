import sys
from fontTools.ttLib import TTFont

SOURCE = "source/asset/font/Okcok-VM66.ttf"
TARGET = "source/asset/font/Okcok-Fixed.ttf"
SHIFT = {
    "period": -650,
    "comma": -1000,
    "ellipsis": -700,
}

font = TTFont(SOURCE)
glyf = font["glyf"]
for name, dy in SHIFT.items():
    glyph = glyf[name]
    coords = glyph.coordinates
    for i in range(len(coords)):
        x, y = coords[i]
        coords[i] = (x, y + dy)
    glyph.recalcBounds(glyf)
font.save(TARGET)
print("saved", TARGET)
