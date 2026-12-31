"""Makes the room backgrounds of the microgames from free photos.

python tools/cut_rooms.py <folder with the downloaded photos>

Sources and licences of every photo are listed in LICENSES.txt.
"""
import sys
from pathlib import Path

from PIL import Image

from cut_photos import save_flat

for name in ("room_1", "room_2", "room_3", "room_4", "room_5", "living_room", "dorm"):
	save_flat(name, Image.open(Path(sys.argv[1]) / f"{name}.jpg"))
