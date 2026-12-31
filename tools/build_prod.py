import argparse
import base64
import hashlib
import mimetypes
import os
import re
import shutil
import struct
import subprocess
import sys
import time
import zlib

PROJECT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
BUILD = os.path.join(PROJECT, "build")
STAGE = os.path.join(BUILD, "stage")
OUT_DIR = os.path.join(BUILD, "prod")
OUT_ZIP = os.path.join(BUILD, "game_prod.zip")
GODOT = os.environ.get("GODOT", "D:/Program Files (x86)/Steam/steamapps/common/Godot Engine/godot.windows.opt.tools.64.exe")
PRESET_NAME = "Web"
TEMPLATE = os.environ.get("WEB_TEMPLATE", "D:/Godot/godot-web-template/web_release.zip")
MISSING_CLASSES = os.path.join(PROJECT, "tools", "web_template", "missing_classes.txt")
ASSET_DIR = "source/asset"
SKIP_DIRS = {".git", ".claude", "build", "__pycache__"}
CACHE = os.path.join(BUILD, "cache")
MUSIC_CLOCK = "script/local/song_player.gd"
PAGE_FILE = re.compile(r"\{\{(source/[^}]+)\}\}")
REF_EXT = (".tscn", ".tres", ".gd", ".godot", ".cfg", ".gdshader", ".gdshaderinc")
AUDIO_EXT = (".ogg",)
IMAGE_EXT = (".png", ".jpg", ".jpeg")
SHADER_EXT = (".gdshader", ".gdshaderinc", ".uid", ".import")
LIMIT_MIB = 10 * 1024 * 1024
LIMIT_MB = 10_000_000


def rel(root, path):
    return os.path.relpath(path, root).replace("\\", "/")


def walk(root, base=".", exts=None):
    for d, dirs, files in os.walk(os.path.join(root, base)):
        dirs[:] = [x for x in dirs if x not in SKIP_DIRS and x != ".godot"]
        for f in files:
            if exts is None or f.lower().endswith(exts):
                yield os.path.join(d, f)


def check_music_clock():
    bad = []
    for p in walk(PROJECT, "script", (".gd",)):
        with open(p, encoding="utf-8") as fh:
            if rel(PROJECT, p) != MUSIC_CLOCK and "get_playback_position(" in fh.read():
                bad.append(rel(PROJECT, p))
    if bad:
        sys.exit("get_playback_position() is about 1 second late on the web, use SongPlayer instead: " + ", ".join(bad))


def check_template_classes():
    with open(MISSING_CLASSES, encoding="utf-8") as fh:
        missing = set(fh.read().split())
    bad = []
    for base in ("script", "source"):
        for p in walk(PROJECT, base, (".gd", ".tscn", ".tres")):
            with open(p, encoding="utf-8") as fh:
                text = fh.read()
            if p.endswith(".gd"):
                text = re.sub(r'"(?:\\.|[^"\\\n])*"|#.*', "", text)
                names = re.findall(r"(?<![.\w])[A-Z]\w+", text)
            else:
                names = re.findall(r'type="(\w+)"', text)
            bad += [f"{name} in {rel(PROJECT, p)}" for name in sorted(set(names) & missing)]
    if bad:
        sys.exit("the small web engine does not have these classes (use another node, enable them in tools/web_template, or build with --stock-template):\n  " + "\n  ".join(bad))


def embed(match):
    path = os.path.join(PROJECT, match.group(1))
    kind = mimetypes.guess_type(path)[0] or "application/octet-stream"
    with open(path, "rb") as fh:
        return f"data:{kind};base64," + base64.b64encode(fh.read()).decode()


def finish_page():
    """Puts the pictures and the font of tools/web_loading/loading.html inside the page."""
    page = os.path.join(OUT_DIR, "index.html")
    with open(page, encoding="utf-8", newline="") as fh:
        text = fh.read()
    if not PAGE_FILE.search(text):
        sys.exit("the Web preset does not use tools/web_loading/loading.html (Custom HTML Shell)")
    with open(page, "w", encoding="utf-8", newline="") as fh:
        fh.write(PAGE_FILE.sub(embed, text))
    for name in ("index.png", "index.png.import"):
        if os.path.exists(os.path.join(OUT_DIR, name)):
            os.remove(os.path.join(OUT_DIR, name))


def make_stage():
    if os.path.isdir(STAGE):
        if os.path.commonpath([STAGE, BUILD]) != BUILD:
            sys.exit("stage path check failed")
        shutil.rmtree(STAGE)
    ignore = shutil.ignore_patterns(*SKIP_DIRS)
    shutil.copytree(PROJECT, STAGE, ignore=ignore)


def collect_references(root):
    refs = set()
    pattern = re.compile(r"res://[^\"'\s)\],]+")
    for p in walk(root, ".", REF_EXT):
        r = rel(root, p)
        if r.startswith(("tools/", "addons/godot_mcp")):
            continue
        with open(p, encoding="utf-8", errors="ignore") as fh:
            for m in pattern.findall(fh.read()):
                refs.add(m[len("res://"):])
    return refs


def find_unreferenced(root, refs):
    out = []
    for p in walk(root, ASSET_DIR):
        r = rel(root, p)
        if r.lower().endswith(SHADER_EXT):
            continue
        if r not in refs:
            out.append(r)
    return sorted(out)


def add_exclusions(root, files):
    path = os.path.join(root, "export_presets.cfg")
    with open(path, encoding="utf-8") as fh:
        text = fh.read()
    m = re.search(r'(exclude_filter=")([^"]*)(")', text)
    if not m:
        sys.exit("exclude_filter not found")
    items = [x.strip() for x in m.group(2).split(",") if x.strip()] + files
    text = text[:m.start()] + m.group(1) + ", ".join(items) + m.group(3) + text[m.end():]
    with open(path, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(text)


def use_template(root, template):
    path = os.path.join(root, "export_presets.cfg")
    with open(path, encoding="utf-8") as fh:
        text = fh.read()
    preset = re.search(r'\[(preset\.\d+)\]\s+name="%s"' % PRESET_NAME, text)
    start = text.index("[%s.options]" % preset.group(1))
    head, options = text[:start], text[start:]
    options = options.replace('custom_template/release=""', 'custom_template/release="%s"' % template, 1)
    with open(path, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(head + options)


def reencode_audio(root, files, rate, quality):
    saved = 0
    for r in files:
        src = os.path.join(root, r)
        tmp = src + ".tmp.ogg"
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", src, "-ac", "1", "-ar", str(rate),
                        "-c:a", "libvorbis", "-q:a", str(quality), tmp], check=True)
        before, after = os.path.getsize(src), os.path.getsize(tmp)
        if after < before:
            os.replace(tmp, src)
            saved += before - after
        else:
            os.remove(tmp)
    return saved


def lossy_images(root, files, quality):
    count = 0
    for r in files:
        imp = os.path.join(root, r + ".import")
        if not os.path.exists(imp):
            continue
        with open(imp, encoding="utf-8") as fh:
            text = fh.read()
        new = re.sub(r"compress/mode=\d+", "compress/mode=1", text)
        new = re.sub(r"compress/lossy_quality=[\d.]+", f"compress/lossy_quality={quality}", new)
        new = new.replace("mipmaps/generate=true", "mipmaps/generate=false")
        if new != text:
            count += 1
            with open(imp, "w", encoding="utf-8", newline="\n") as fh:
                fh.write(new)
    return count


def run_godot(args):
    return subprocess.run([GODOT, "--headless", "--path", STAGE] + args, capture_output=True, text=True)


def compressor(iterations):
    try:
        from zopfli.zlib import compress as z

        def cached(data):
            path = os.path.join(CACHE, f"{hashlib.sha256(data).hexdigest()}_{iterations}.deflate")
            if not os.path.exists(path):
                os.makedirs(CACHE, exist_ok=True)
                packed = z(data, numiterations=iterations, blocksplittingmax=0)[2:-4]
                with open(path, "wb") as fh:
                    fh.write(packed)
            with open(path, "rb") as fh:
                return fh.read()
        return cached, "zopfli"
    except ImportError:
        def fallback(data):
            c = zlib.compressobj(9, zlib.DEFLATED, -15)
            return c.compress(data) + c.flush()
        return fallback, "zlib (pip install zopfli untuk hasil lebih kecil)"


def write_zip(src_dir, out, iterations):
    pack, name = compressor(iterations)
    entries = []
    with open(out, "wb") as f:
        for fname in sorted(os.listdir(src_dir)):
            with open(os.path.join(src_dir, fname), "rb") as fh:
                data = fh.read()
            packed = pack(data)
            method = 8
            if len(packed) >= len(data):
                method, packed = 0, data
            crc = zlib.crc32(data) & 0xFFFFFFFF
            nm = fname.encode()
            offset = f.tell()
            f.write(struct.pack("<IHHHHHIIIHH", 0x04034B50, 20, 0, method, 0, 0x21, crc, len(packed), len(data), len(nm), 0) + nm + packed)
            entries.append((nm, method, crc, len(packed), len(data), offset))
        start = f.tell()
        for nm, method, crc, csize, usize, offset in entries:
            f.write(struct.pack("<IHHHHHHIIIHHHHHII", 0x02014B50, 20, 20, 0, method, 0, 0x21, crc, csize, usize, len(nm), 0, 0, 0, 0, 0, offset) + nm)
        size = f.tell() - start
        f.write(struct.pack("<IHHHHIIH", 0x06054B50, 0, 0, len(entries), len(entries), size, start, 0))
    return name


def main():
    ap = argparse.ArgumentParser(description="Build the web export from a temporary optimized copy. The project itself is never changed.")
    ap.add_argument("--rate", type=int, default=48000)
    ap.add_argument("--audio-quality", type=float, default=0.0)
    ap.add_argument("--image-quality", type=float, default=0.8)
    ap.add_argument("--iterations", type=int, default=15)
    ap.add_argument("--no-optimize", action="store_true")
    ap.add_argument("--stock-template", action="store_true")
    args = ap.parse_args()
    t0 = time.time()

    check_music_clock()
    custom = os.path.exists(TEMPLATE) and not args.stock_template
    if custom:
        check_template_classes()
    print("1/5 stage copy")
    make_stage()
    if custom:
        use_template(STAGE, TEMPLATE)
    print("    engine:", TEMPLATE if custom else "stock Godot template")
    if not args.no_optimize:
        print("2/5 optimize (stage only)")
        refs = collect_references(STAGE)
        unref = find_unreferenced(STAGE, refs)
        add_exclusions(STAGE, unref)
        used = [rel(STAGE, p) for p in walk(STAGE, ASSET_DIR) if rel(STAGE, p) in refs]
        saved = reencode_audio(STAGE, [r for r in used if r.lower().endswith(AUDIO_EXT)], args.rate, args.audio_quality)
        imgs = lossy_images(STAGE, [r for r in used if r.lower().endswith(IMAGE_EXT)], args.image_quality)
        print(f"    excluded {len(unref)} unreferenced files, audio -{saved} B, {imgs} images -> lossy webp")
    print("3/5 import")
    run_godot(["--import"])
    print("4/5 export")
    os.makedirs(OUT_DIR, exist_ok=True)
    for f in os.listdir(OUT_DIR):
        os.remove(os.path.join(OUT_DIR, f))
    r = run_godot(["--export-release", PRESET_NAME, os.path.join(OUT_DIR, "index.html")])
    if not os.path.exists(os.path.join(OUT_DIR, "index.html")):
        print(r.stdout[-2000:], r.stderr[-2000:])
        sys.exit("export failed")
    finish_page()
    print("5/5 zip")
    name = write_zip(OUT_DIR, OUT_ZIP, args.iterations)
    size = os.path.getsize(OUT_ZIP)
    for f in sorted(os.listdir(OUT_DIR)):
        print(f"    {f:40} {os.path.getsize(os.path.join(OUT_DIR, f)):>10}")
    print(f"{OUT_ZIP} [{name}]: {size} B = {size / 1048576:.3f} MiB = {size / 1e6:.3f} MB")
    print("limit MiB:", "OK" if size <= LIMIT_MIB else "OVER", "| limit decimal:", "OK" if size <= LIMIT_MB else "OVER", f"| {time.time() - t0:.0f}s")


if __name__ == "__main__":
    main()
