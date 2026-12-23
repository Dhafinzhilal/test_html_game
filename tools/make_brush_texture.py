import math
import random
from PIL import Image, ImageDraw, ImageFilter

SCALE = 4
WIDTH = 128
HEIGHT = 22
STROKE = 10
SEED = 11

random.seed(SEED)
full = WIDTH * 3 * SCALE
height = HEIGHT * SCALE

core = Image.new("L", (full, height), 0)
draw = ImageDraw.Draw(core)
period = WIDTH * SCALE
for x in range(full):
    phase = 2.0 * math.pi * x / period
    center = height / 2 + SCALE * (0.9 * math.sin(phase) + 0.5 * math.sin(phase * 3 + 1.0))
    half = STROKE * SCALE / 2 * (1.0 + 0.10 * math.sin(phase * 2 + 0.5) + 0.06 * math.sin(phase * 5))
    draw.line([(x, center - half), (x, center + half)], fill=255)

soft = core.filter(ImageFilter.GaussianBlur(SCALE * 1.5))
grain = Image.new("L", core.size)
grain.putdata([random.randint(0, 255) for _ in range(full * height)])
mix = Image.new("L", core.size)
mix.putdata([0 if s < 30 else max(0, min(255, int((s - 90 + (g - 128) * 0.7) * 3.2))) for s, g in zip(soft.getdata(), grain.getdata())])
mix = mix.filter(ImageFilter.GaussianBlur(SCALE * 0.5))
mix = mix.resize((WIDTH * 3, HEIGHT), Image.LANCZOS).crop((WIDTH, 0, WIDTH * 2, HEIGHT))

brush = Image.new("RGBA", mix.size, (255, 255, 255, 0))
brush.putalpha(mix)
brush.save("source/asset/ui/bubble_brush.png")
print(brush.size)
