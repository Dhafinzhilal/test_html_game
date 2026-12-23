import sys, os, struct, zlib, time
sys.path.insert(0, sys.argv[3])
from zopfli.zlib import compress as zcompress
src, out = sys.argv[1], sys.argv[2]
iters = int(sys.argv[4]) if len(sys.argv) > 4 else 15
t = time.time()
entries = []
with open(out, "wb") as f:
    for name in sorted(os.listdir(src)):
        data = open(os.path.join(src, name), "rb").read()
        packed = zcompress(data, numiterations=iters)[2:-4]
        if len(packed) >= len(data):
            method, packed = 0, data
        else:
            method = 8
        crc = zlib.crc32(data) & 0xFFFFFFFF
        nm = name.encode()
        offset = f.tell()
        f.write(struct.pack("<IHHHHHIIIHH", 0x04034B50, 20, 0, method, 0, 0x21, crc, len(packed), len(data), len(nm), 0) + nm + packed)
        entries.append((nm, method, crc, len(packed), len(data), offset))
        print(name, len(data), len(packed), round(time.time() - t), flush=True)
    cd_start = f.tell()
    for nm, method, crc, csize, usize, offset in entries:
        f.write(struct.pack("<IHHHHHHIIIHHHHHII", 0x02014B50, 20, 20, 0, method, 0, 0x21, crc, csize, usize, len(nm), 0, 0, 0, 0, 0, offset) + nm)
    cd_end = f.tell()
    f.write(struct.pack("<IHHHHIIH", 0x06054B50, 0, 0, len(entries), len(entries), cd_end - cd_start, cd_start, 0))
print("total", os.path.getsize(out), round(os.path.getsize(out) / 1048576, 3), "MiB")
