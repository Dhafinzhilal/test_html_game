import array
import os
import subprocess
import tempfile
import wave

SOURCE = "source/asset/music/wacky_wobblings.ogg"
TARGET = "source/asset/music/wacky_wobblings_cues.ogg"
RATE = 48000
BEAT = 60 / 88
FADE_START = 0.012
FADE_END = 0.002

CUES = [
    ("intro", [(0, 25)]),
    ("scored_main", [(56, 59), (71, 72), (4, 9)]),
    ("missed_main", [(36, 38), (70, 72), (4, 9)]),
    ("missed_main_2", [(36, 49)]),
    ("scored_speed", [(64, 68), (70, 72), (4, 9)]),
    ("missed_speed", [(36, 38), (68, 72), (4, 9)]),
    ("scored_end", [(64, 72)]),
    ("missed_end", [(36, 39), (67, 72)]),
]

MARKS = [
    ("main", "intro", 4),
    ("main_3", "intro", 12),
    ("main_speed", "intro", 14),
    ("main_2", "missed_main_2", 4),
]


def frame(beat):
    return round(beat * BEAT * RATE)


def build(song):
    out = array.array("h")
    starts = {}
    beat = 0
    for name, parts in CUES:
        starts[name] = beat
        at = beat
        for index, (first, last) in enumerate(parts):
            piece = song[frame(first) * 2:frame(last) * 2]
            position = frame(at) * 2
            out.extend([0] * (position + len(piece) - len(out)))
            out[position:position + len(piece)] = piece
            if index:
                blend(out, song, frame(at), frame(first))
            at += last - first
        beat = at + 1
        beat += beat % 2
        ramp_out(out, frame(at))
    out.extend([0] * max(0, frame(beat) * 2 - len(out)))
    return out, starts


def blend(out, song, at, source):
    begin, end = round(FADE_START * RATE), round(FADE_END * RATE)
    for back in range(begin, 0, -1):
        mix = min(1.0, (begin - back) / (begin - end))
        for channel in (0, 1):
            old = out[(at - back) * 2 + channel]
            new = song[(source - back) * 2 + channel]
            out[(at - back) * 2 + channel] = round(old * (1 - mix) + new * mix)


def ramp_out(out, at):
    count = min(round(FADE_START * RATE), len(out) // 2)
    for back in range(count, 0, -1):
        index = (min(at, len(out) // 2) - back) * 2
        for channel in (0, 1):
            out[index + channel] = round(out[index + channel] * back / count)


def main():
    with tempfile.TemporaryDirectory() as folder:
        raw, mixed = os.path.join(folder, "song.raw"), os.path.join(folder, "cues.wav")
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", SOURCE, "-ar", str(RATE), "-ac", "2", "-f", "s16le", raw], check=True)
        song = array.array("h")
        with open(raw, "rb") as file:
            song.frombytes(file.read())
        out, starts = build(song)
        for name, cue, offset in MARKS:
            starts[name] = starts[cue] + offset
        with wave.open(mixed, "wb") as file:
            file.setnchannels(2)
            file.setsampwidth(2)
            file.setframerate(RATE)
            file.writeframes(out.tobytes())
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", mixed, "-c:a", "libvorbis", "-q:a", "4", TARGET], check=True)
    for name, beat in starts.items():
        print(f'\t&"{name}": {beat},')


main()
