#!/usr/bin/env python3
"""Build PHENOMENA-Enigma.adf from the sources in src/ and disk/.

usage: build.py [<original.adf>]

Every program is assembled with vasm (Motorola syntax, -devpac), cut or padded to
whole tracks, scrambled, and put on its tracks. What is not part of the demo but still
is on the original disk (see README.md, "Things left on the disk") is made here too.
The result is build/PHENOMENA-Enigma.adf, and it is compared with the original.
"""
import concurrent.futures
import hashlib
import os
import struct
import subprocess
import sys

ROOT = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(ROOT, "src")
OUT = os.path.join(ROOT, "build")
ASM = ["vasmm68k_mot", "-quiet", "-Fbin", "-devpac"]

SECTOR = 512
TRACK = 11 * SECTOR
CYLINDER = 2 * TRACK

KEY1 = 0x94637281                       # loading picture and main program
KEY2 = 0x72122802                       # the ten parts

# source, first cylinder, tracks, key  (the same numbers as in boot.s and main.s)
PROGRAMS = [
    ("loadpic.s", 1, 4, KEY1),
    ("main.s", 3, 33, KEY1),
    ("Part1.s", 21, 8, KEY2),
    ("Part3.s", 25, 4, KEY2),
    ("Part7.s", 27, 2, KEY2),
    ("Part2.s", 28, 3, KEY2),
    ("Part6.s", 30, 2, KEY2),
    ("Part4.s", 31, 3, KEY2),
    ("Part5.s", 33, 2, KEY2),
    ("Part8.s", 34, 6, KEY2),
    ("Part9.s", 41, 54, KEY2),
    ("Part10.s", 68, 6, KEY2),
]
OTHERS = ["boot.s", "saver.s", "Part10_old.s"]


def assemble(name):
    out = os.path.join(OUT, name[:-2] + ".bin")
    r = subprocess.run(ASM + ["-o", out, name], cwd=SRC, capture_output=True, text=True)
    if r.returncode:
        raise SystemExit("%s:\n%s%s" % (name, r.stdout, r.stderr))
    with open(out, "rb") as f:
        return f.read()


def longs(b):
    return struct.unpack(">%dI" % (len(b) // 4), b)


def crypt(b, key):
    return struct.pack(">%dI" % (len(b) // 4), *(x ^ key for x in longs(b)))


def cut(name, b, size):
    """The sources end with the screens and buffers (ds.w). They are not on the disk."""
    if any(b[size:]):
        raise SystemExit("%s: does not fit in %d bytes" % (name, size))
    return b[:size] + bytes(size - len(b[:size]))


# ------------------------------------------------------------------ boot track

def carry_sum(b):
    s = 0
    for x in longs(b):
        s += x
        s = (s & 0xFFFFFFFF) + (s >> 32)
    return s


def mfm_buffer(track, buf):
    """The track saver (saver.s) wrote track 0 from memory, and its MFM buffer was a part of
    that track. So encode the track into itself, sector by sector, as the saver did."""
    M = 0x55555555

    def fix(p):                                     # FixKlocka
        if p < TRACK:
            if track[p - 1] & 1:
                track[p] &= 0x7F
            elif not track[p] & 0x40:
                track[p] |= 0x80

    def put(p, data):
        if p < TRACK:
            track[p:p + len(data)] = data[:TRACK - p]

    def encode(p, values):                          # data bits (mask $55) + clock bits
        n = 32 * len(values)
        v = int.from_bytes(struct.pack(">%dI" % len(values), *values), "big")
        inv = ~v & int.from_bytes(b"\x55" * (n // 8), "big")
        v |= inv << 1 & (inv >> 1 | 1 << n - 1) & (1 << n) - 1
        put(p, v.to_bytes(n // 8, "big"))
        fix(p)
        fix(p + n // 8)

    for s in range(11):
        p = buf + s * 0x440
        if p >= TRACK:
            break
        data = longs(bytes(track[s * SECTOR:(s + 1) * SECTOR]))
        info = 0xFF000000 | s << 8 | 11 - s
        encode(p, [0, 0])
        put(p + 4, b"\x44\x89\x44\x89")
        encode(p + 8, [info >> 1 & M, info & M] + [0] * 8)
        encode(p + 0x30, [0, (info >> 1 ^ info) & M])
        bits = [x >> 1 & M for x in data] + [x & M for x in data]
        encode(p + 0x40, bits)
        total = 0
        for x in bits:
            total ^= x
        encode(p + 0x38, [0, total])


def boot_track(boot, saver):
    if len(boot) != 1024 or carry_sum(boot) != 0xFFFFFFFF:
        raise SystemExit("boot.s: wrong checksum or size")
    track = bytearray(boot + bytes(12) + saver)
    buf = len(track)
    track += bytes(TRACK - buf)
    mfm_buffer(track, buf)
    return bytes(track)


# ------------------------------------------------------------------ the dos part

DAY = 4718                                          # 2 December 1990
ROOTBLOCK, BITMAP, OLD_BITMAP, HEADER = 880, 884, 881, 882
# where dos put the blocks of the file
FILE = ([883] + list(range(869, 880)) + list(range(858, 869)) + list(range(847, 858))
        + list(range(836, 847)) + list(range(825, 836)) + list(range(814, 823)))


def checksum(words, pos):
    words[pos] = 0
    words[pos] = -sum(words) & 0xFFFFFFFF
    return struct.pack(">128I", *words)


def bstr(s, size):
    b = bytes([len(s)]) + s.encode("latin-1")
    return list(longs(b + bytes(size - len(b))))


def name_hash(name):
    h = len(name)
    for c in name.upper():
        h = (h * 13 + ord(c)) & 0x7FF
    return h % 72


def dos_file(name, data, header, blocks, date):
    """A file in the old file system: a header, and blocks with 488 bytes of data each. Dos
    did not clear the end of the last one, it still has the data from three blocks before."""
    out = {}
    last = len(blocks) - 1
    for i, n in enumerate(blocks):
        part = data[i * 488:(i + 1) * 488]
        rest = data[(last - 3) * 488:(last - 2) * 488][len(part):]
        following = blocks[i + 1] if i + 1 < len(blocks) else 0
        out[n] = checksum([8, header, i + 1, len(part), following, 0]
                          + list(longs(part + rest)), 5)
    w = [0] * 128
    w[0:5] = 2, header, len(blocks), 0, blocks[0]
    for i, n in enumerate(blocks):
        w[77 - i] = n
    w[81] = len(data)
    w[105:108] = date
    w[108:112] = bstr(name, 16)
    w[125], w[127] = ROOTBLOCK, 0xFFFFFFFD
    out[header] = checksum(w, 5)
    return out


def root_block(volume, files):
    w = [0] * 128
    w[0], w[3] = 2, 72
    for name, header in files:
        w[6 + name_hash(name)] = header
    w[78], w[79] = 0xFFFFFFFF, BITMAP
    w[105:108] = DAY, 1337, 135                     # last changed: 22:17
    w[108:113] = bstr(volume, 20)
    w[118:121] = DAY, 1337, 448
    w[121:124] = DAY, 1339, 2379                    # created: 22:19 (yes, after that)
    w[127] = 1
    return checksum(w, 5)


def bitmap(used, tail=bytes(288)):
    """1 = free. Only 56 longwords are used."""
    w = [0] + [0xFFFFFFFF] * 54 + [0x3FFFFFFF] + list(longs(tail))
    for n in used:
        w[1 + (n - 2) // 32] &= ~(1 << (n - 2) % 32)
    return checksum(w, 0)


# ------------------------------------------------------------------ the whole disk

def pattern(cylinder, side):
    """What the format program left on a track: "DOS",0 or:ed with the cylinder and with the
    longword number inside the cylinder."""
    first = 0x444F5300 | cylinder << 16
    n = TRACK // 4
    return struct.pack(">%dI" % n, *(first | side * n + i for i in range(n)))


def make_disk(code):
    disk = bytearray(160 * TRACK)

    def put(block, data):
        disk[block * SECTOR:block * SECTOR + len(data)] = data

    def track(cylinder, side):
        return (cylinder * 2 + side) * 11

    # 1. the demo
    put(0, boot_track(code["boot.s"], code["saver.s"]))
    for name, cylinder, tracks, key in PROGRAMS:
        put(track(cylinder, 0), crypt(cut(name, code[name], tracks * TRACK), key))

    # 2. the dos part, with a file that nobody should see
    name = "Part10.$35500"
    old = code["Part10_old.s"][:31332]              # saved up to the screen buffer
    for n, b in dos_file(name, old, HEADER, FILE, (DAY, 1337, 342)).items():
        put(n, b)
    put(ROOTBLOCK, root_block("Enigma-Azatoth-1991", [(name, HEADER)]))
    # the bitmap was written from a buffer with one more old block of the file in it
    put(BITMAP, bitmap([ROOTBLOCK, BITMAP, HEADER] + FILE, old[62 * 488 + 200:63 * 488]))
    put(OLD_BITMAP, bitmap([ROOTBLOCK, OLD_BITMAP]))

    # 3. tracks that never were used
    put(track(0, 1), pattern(0, 1))
    put(track(29, 1), pattern(29, 1))
    put(track(19, 1), crypt(bytes(3 * TRACK), KEY1))

    # 4. rests of older versions of the demo.
    # Part 5 was on cylinder 32 before, and it had wrong wait instructions
    part5 = bytearray(cut("Part5.s", code["Part5.s"], 2 * TRACK)[TRACK:])
    floor = 0x377CD - 0x35500 - TRACK
    for i in range(7):
        part5[floor + 8 * i] = 0x01
        part5[floor + 8 * i + 2] = 0x00
    put(track(32, 1), crypt(part5, KEY2))
    # Part 9 was on cylinder 37, with other addresses, and only the first 82 sectors of it
    # were scrambled. The file came later and took some of the sectors
    part9 = code["Part9.s"]
    put(823, crypt(part9[0x1250:0x1250 + 2 * SECTOR], KEY2))
    put(885, crypt(part9[0x8810:0x8810 + 11 * SECTOR], KEY2))
    put(896, part9[0x9E10:0x9E10 + 6 * SECTOR])
    # and sectors of deleted files
    put(1562, read("deleted_files.bin"))
    return bytes(disk)


def read(name):
    with open(os.path.join(ROOT, "disk", name), "rb") as f:
        return f.read()


def main():
    original = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "PHENOMENA-Enigma.adf")
    os.makedirs(OUT, exist_ok=True)
    names = [p[0] for p in PROGRAMS] + OTHERS
    with concurrent.futures.ThreadPoolExecutor() as pool:
        code = dict(zip(names, pool.map(assemble, names)))
    disk = make_disk(code)
    path = os.path.join(OUT, "PHENOMENA-Enigma.adf")
    with open(path, "wb") as f:
        f.write(disk)
    print("%s: %d bytes, sha1 %s" % (os.path.relpath(path), len(disk),
                                     hashlib.sha1(disk).hexdigest()))
    if not os.path.exists(original):
        print("no original to compare with")
        return
    with open(original, "rb") as f:
        good = f.read()
    if disk == good:
        print("identical to", os.path.relpath(original))
        return
    bad = [n for n in range(max(len(disk), len(good)) // SECTOR)
           if disk[n * SECTOR:(n + 1) * SECTOR] != good[n * SECTOR:(n + 1) * SECTOR]]
    raise SystemExit("DIFFERENT in %d sectors: %s" % (len(bad), bad[:40]))


if __name__ == "__main__":
    main()
