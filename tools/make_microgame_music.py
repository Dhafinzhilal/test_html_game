"""Makes the microgame songs fit the main theme (Wacky Wobblings: 88 BPM, B flat major / G minor).

python tools/make_microgame_music.py <folder with the Looptober MP3 files>

Every loop is cut to whole bars, moved to the key of the main theme and stretched to a tempo that
shares its beat: 88, 117.33 (4:3), 132 (3:2) or 176 (2:1) BPM. Needs numpy and an ffmpeg with rubberband.
"""
import re
import subprocess
import sys
from pathlib import Path

import numpy as np

RATE = 44100
THEME_BPM = 88.0
LOUDNESS = -17.0
SEAM = 0.008
OUT = Path(__file__).parent.parent / "source/asset/music/microgame"

# file: (track, BPM of the track, bars to keep, semitones, tempo compared to the main theme)
SONGS = {
	"basement": ("59 - Basement", 84, 8, 3, 1),  # midnight_meal
	"goofus_doofus": ("46 - Goofus Doofus", 106, 4, -2, 4 / 3),  # organize_dolls
	"ditty": ("33 - Ditty", 154, 8, 0, 2),  # pluck_flower
	"wayfinding": ("25 - Wayfinding", 100, 8, -2, 4 / 3),  # meet_me
	"which_cup": ("08 - Which Cup", 76, 4, 3, 1),  # focus_card
	"hi_cycle": ("71 - Hi Cycle", 116, 4, -2, 4 / 3),  # erase_board
	"forgiveness": ("05 - Forgiveness", 87, 4, -2, 1),  # star_gazer
	"fast_food": ("19 - Fast Food", 115, 4, 3, 4 / 3),  # fruit_slice
	"annoying": ("58 - Annoying", 124, 4, -2, 4 / 3),  # shake_tree
	"four_square": ("16 - Four Square", 86, 4, -2, 1),  # smile_photo
	"hallow": ("65 - Hallow", 124, 4, -2, 4 / 3),  # copy_drawing
}


def ffmpeg(args, data=None):
	return subprocess.run(["ffmpeg", "-v", "error", "-nostdin" if data is None else "-y", *args],
		input=data, capture_output=True, check=True)


def pcm(result):
	return np.frombuffer(result.stdout, np.float32)


def loudness(samples):
	log = subprocess.run(["ffmpeg", "-nostats", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-",
		"-af", "ebur128", "-f", "null", "-"], input=samples.astype(np.float32).tobytes(), capture_output=True).stderr
	return float(re.findall(r"I:\s+(-?[\d.]+) LUFS", log.decode())[-1])


def cut(path, bpm, bars):
	song = pcm(ffmpeg(["-i", str(path), "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"]))
	loop = song[:round(bars * 240 / bpm * RATE)].copy()
	seam = round(SEAM * RATE)
	fade = np.linspace(0, 1, seam)
	loop[-seam:] = loop[-seam:] * (1 - fade) + song[-seam:] * fade
	return loop


def process(loop, filters, length):
	"""Filters three rounds and keeps the middle one, so the loop has no seam."""
	raw = ["-f", "f32le", "-ar", str(RATE), "-ac", "1"]
	rounds = pcm(ffmpeg([*raw, "-i", "-", "-af", filters, *raw, "-"], np.tile(loop, 3).tobytes()))
	return rounds[length:2 * length]


def make(folder, name):
	track, bpm, bars, semitones, tempo = SONGS[name]
	target = THEME_BPM * tempo
	length = round(bars * 240 / target * RATE)
	song = process(cut(folder / f"{track}.mp3", bpm, bars),
		f"rubberband=tempo={target / bpm:.8f}:pitch={2 ** (semitones / 12):.8f}:pitchq=quality", length)
	for _round in range(2):
		gain = LOUDNESS - loudness(np.tile(song, 2))
		song = process(song, f"volume={gain:.2f}dB,alimiter=limit=0.84:level=0:latency=1", length)
	ffmpeg(["-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "3",
		str(OUT / f"{name}.ogg")], song.astype(np.float32).tobytes())
	print(f"{name}: {length / RATE:.2f} s, {target:.1f} BPM, {semitones:+d} semitones, {loudness(np.tile(song, 2)):.1f} LUFS")


if __name__ == "__main__":
	for song_name in SONGS:
		make(Path(sys.argv[1]), song_name)
