"""Cuts the free photos of the photo-realistic microgames.

python tools/cut_photos.py <folder with the downloaded photos>

Sources and licences of every photo are listed in LICENSES.txt.
"""
import math
import sys
from collections import deque
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageOps, ImageStat

Image.MAX_IMAGE_PIXELS = None
OUT = Path(__file__).parent.parent / "source/asset/story_group/tutorial/microgame/photo"
PIXEL = 3.2
SCREEN = (400, 225)
SOFTNESS = 0.45

# Average colour of each picture, picked to sit next to the noodle bowl drawing (warm light, yellow greens, dark brown).
TONES = {
	"packet": (150, 143, 128), "noodle": (208, 182, 122), "egg": (226, 211, 156), "veggie": (148, 158, 62),
	"veggie_cut": (134, 152, 70), "onion": (150, 98, 48), "pot": (128, 122, 110), "stove": (74, 68, 64),
	"knob": (186, 172, 148), "board": (196, 154, 98), "foam": (232, 224, 200), "counter": (196, 188, 166),
	"table": (150, 102, 60), "night": (44, 54, 92), "meadow": (128, 142, 96), "field": (134, 136, 106),
	"room_1": (128, 104, 80), "room_2": (150, 124, 90), "room_3": (118, 108, 84), "room_4": (160, 134, 98),
	"room_5": (138, 122, 104), "living_room": (176, 158, 128), "dorm": (150, 142, 124),
}

FOIL = [(120, 152), (170, 148), (262, 110), (360, 95), (455, 90), (475, 85), (580, 110), (690, 122), (745, 160),
	(760, 128), (785, 115), (815, 205), (835, 270), (862, 370), (872, 440), (885, 488), (800, 525), (755, 520),
	(640, 528), (440, 520), (355, 530), (250, 500), (165, 460), (145, 440), (140, 350), (135, 250), (128, 200)]
PAK = [(100, 110), (135, 60), (190, 38), (225, 42), (260, 95), (278, 145), (310, 110), (350, 85), (390, 85), (410, 120),
	(400, 180), (388, 245), (420, 262), (455, 262), (468, 310), (460, 395), (420, 420), (410, 465), (385, 482), (440, 505),
	(430, 525), (365, 525), (330, 510), (290, 540), (280, 550), (300, 600), (350, 670), (400, 750), (410, 800), (395, 870),
	(335, 912), (315, 890), (270, 830), (250, 760), (245, 790), (225, 850), (180, 905), (130, 922), (70, 905), (20, 850),
	(15, 770), (25, 720), (70, 630), (110, 550), (130, 500), (125, 450), (95, 370), (88, 290), (95, 200)]
VEG = [(400, 180), (480, 185), (520, 168), (600, 185), (610, 225), (690, 255), (745, 290), (752, 340), (735, 360),
	(750, 410), (700, 490), (722, 490), (728, 565), (640, 575), (635, 665), (590, 670), (600, 690), (560, 745), (530, 738),
	(410, 740), (315, 720), (305, 655), (320, 640), (300, 615), (180, 632), (118, 600), (130, 570), (200, 530), (200, 485),
	(270, 470), (205, 420), (205, 380), (240, 365), (255, 355), (250, 300), (370, 270), (385, 262), (430, 235), (400, 215)]
BOARD = [(64, 126), (708, 130), (708, 560), (66, 564)]


def polygon(size, points):
	mask = Image.new("L", size)
	ImageDraw.Draw(mask).polygon(points, fill=255)
	return mask


def ellipse(size, center, radius):
	mask = Image.new("L", size)
	box = [center[0] - radius, center[1] - radius, center[0] + radius, center[1] + radius]
	ImageDraw.Draw(mask).ellipse(box, fill=255)
	return mask


def where(image, test):
	mask = Image.new("L", image.size)
	mask.putdata([255 if test(*p) else 0 for p in image.get_flattened_data()])
	return mask


def biggest(mask):
	"""Keeps the largest blob and fills its holes."""
	w, h = mask.size
	data = list(mask.get_flattened_data())
	seen, best = bytearray(w * h), []
	for start in range(w * h):
		if data[start] < 128 or seen[start]:
			continue
		seen[start] = 1
		blob, queue = [start], deque([start])
		while queue:
			i = queue.popleft()
			x = i % w
			for j in (i - w, i + w, i - 1 if x else -1, i + 1 if x < w - 1 else -1):
				if 0 <= j < w * h and not seen[j] and data[j] >= 128:
					seen[j] = 1
					blob.append(j)
					queue.append(j)
		best = max(best, blob, key=len)
	out = bytearray(w * h)
	for i in best:
		out[i] = 255
	solid = ImageOps.expand(Image.frombytes("L", (w, h), bytes(out)), 1, 0)
	outside = solid.copy()
	ImageDraw.floodfill(outside, (0, 0), 128)
	return ImageOps.crop(outside.point(lambda v: 0 if v == 128 else 255), 1)


def grow(mask, size):
	return mask.filter(ImageFilter.MaxFilter(size))


def shrink(mask, size):
	return mask.filter(ImageFilter.MinFilter(size))


def soften(image, scale):
	return image.filter(ImageFilter.GaussianBlur(scale * SOFTNESS))


def tone(name, image, mask=None):
	"""Moves the average colour to the one in TONES, by gamma, so black and white stay in place."""
	mean = ImageStat.Stat(image, mask).mean
	bands = []
	for band, old, new in zip(image.split(), mean, TONES[name]):
		gamma = math.log(new / 255) / math.log(max(old, 1) / 255)
		bands.append(band.point([round(255 * (v / 255) ** gamma) for v in range(256)]))
	return Image.merge("RGB", bands)


def save(name, image, mask, width):
	box = mask.getbbox()
	image, mask = image.convert("RGB").crop(box), mask.crop(box)
	size = (round(width / PIXEL), round(image.height * width / image.width / PIXEL))
	image = tone(name, soften(image, image.width / size[0]), mask).resize(size, Image.BOX)
	image.putalpha(mask.resize(size, Image.BOX).point(lambda v: 255 if v > 127 else 0))
	image.save(OUT / f"{name}.png", optimize=True)


def save_flat(name, image):
	image = ImageOps.fit(image.convert("RGB"), (SCREEN[0] * 3, SCREEN[1] * 3), Image.LANCZOS)
	tone(name, soften(image, 3)).resize(SCREEN, Image.BOX).save(OUT / f"{name}.png", optimize=True)


def panorama(image, start, angle=95, pitch=0.489):
	w, h = image.size
	width = int(w * angle / 360)
	height = width * 9 // 16
	image = ImageChops.offset(image.convert("RGB"), -int(w * start), 0)
	top = int(h * pitch) - height // 2
	return image.crop((0, top, width, top + height))


def main():
	folder = Path(sys.argv[1])
	photo = lambda name: Image.open(folder / f"{name}.jpg").convert("RGB")
	OUT.mkdir(parents=True, exist_ok=True)

	foil = photo("foil1")
	save("packet", foil, polygon(foil.size, FOIL), 300)

	noodle = photo("noodle")
	mask = where(noodle, lambda r, g, b: r - b > 30)
	save("noodle", noodle, shrink(biggest(shrink(grow(mask, 9), 9)), 3), 210)

	egg = photo("egg_pan")
	mask = ImageChops.multiply(where(egg, lambda r, g, b: max(r, g) > 135), polygon(egg.size, [(270, 170), (600, 170), (600, 490), (270, 490)]))
	save("egg", egg, shrink(biggest(mask), 3), 130)

	pak = photo("pak8")
	mask = ImageChops.multiply(where(pak, lambda r, g, b: b - r < 32), polygon(pak.size, PAK))
	mask = biggest(grow(shrink(mask, 5), 5))
	save("veggie", pak.transpose(Image.ROTATE_90), mask.transpose(Image.ROTATE_90), 340)

	veg = photo("veg")
	mask = ImageChops.multiply(where(veg, lambda r, g, b: g >= r - 2 or r < 110), polygon(veg.size, VEG))
	save("veggie_cut", veg, grow(shrink(shrink(grow(mask, 7), 7), 5), 5), 190)

	onion = photo("onion")
	strands = where(onion, lambda r, g, b: r - b > 60)
	heap = ImageChops.multiply(grow(strands, 9), ellipse(onion.size, (610, 250), 140))
	edge = ImageChops.multiply(strands, ellipse(onion.size, (610, 250), 200))
	save("onion", onion, biggest(ImageChops.lighter(heap, edge)), 180)

	pot = photo("pot")
	center, radius = (468, 432), 430
	full = Image.new("RGB", (radius * 2, radius * 2))
	full.paste(pot, (radius - center[0], radius - center[1]))
	seam = radius - center[1] + pot.height
	fade = Image.new("L", full.size, 255)
	fade.paste(Image.linear_gradient("L").rotate(180).resize((full.width, 110)), (0, seam - 110))
	ImageDraw.Draw(fade).rectangle([0, seam, full.width, full.height], fill=0)
	full = Image.composite(full, ImageOps.flip(full), fade)
	size, middle = full.size, (radius, radius)
	rim = ImageChops.subtract(ellipse(size, middle, radius), ellipse(size, middle, radius - 26))
	full = Image.composite(ImageEnhance.Brightness(full).enhance(1.9), full, rim.filter(ImageFilter.GaussianBlur(5)))
	save("pot", full, ellipse(size, middle, radius - 2), 340)

	steel = photo("steel").crop((60, 60, 640, 734))
	mask = Image.new("L", steel.size)
	ImageDraw.Draw(mask).rounded_rectangle([0, 0, steel.width - 1, steel.height - 1], 40, fill=255)
	save("stove", steel, mask, 430)

	flame = photo("flame")
	glow = flame.getchannel("G").point(lambda v: max(0, min(255, (v - 45) * 3)))
	small = flame.crop((454 - 365, 446 - 365, 454 + 365, 446 + 365))
	small.putalpha(glow.crop((454 - 365, 446 - 365, 454 + 365, 446 + 365)))
	small.resize((round(430 / PIXEL), round(430 / PIXEL)), Image.BOX).save(OUT / "flame.png", optimize=True)

	knob = photo("knob")
	save("knob", knob, ellipse(knob.size, (374, 173), 92), 120)

	board = photo("board")
	save("board", board, polygon(board.size, BOARD), 480)

	foam = photo("foam")
	pale = ImageOps.autocontrast(ImageOps.grayscale(foam.crop((350, 245, 630, 525)))).point(lambda v: 175 + v * 80 // 255)
	pale = ImageOps.colorize(pale, (0, 0, 0), (255, 252, 240))
	save("foam", pale, ellipse(pale.size, (140, 140), 138), 360)

	tiles = photo("tiles").crop((0, 0, 2048, 1152))
	average = Image.new("RGB", tiles.size, tuple(round(v) for v in ImageStat.Stat(tiles).mean))
	save_flat("counter", Image.blend(tiles, average, 0.55))
	save_flat("table", photo("wood_hinoki"))
	save_flat("night", photo("night7"))
	meadow = photo("evening_meadow")
	save_flat("meadow", panorama(meadow, 0.75))
	save_flat("field", panorama(photo("cloud_layers"), 0.0))


if __name__ == "__main__":
	main()
