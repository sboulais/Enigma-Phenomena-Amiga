#!/usr/bin/env python3
"""Build the Mental Hangover disk from the sources and compare it with the
original disk image.

usage: build.py                assemble the boot block, the main program and the
                               9 parts with vasmm68k_mot, write
                               build/Scoopex-MentalHangover.adf and compare it
                               with Scoopex-MentalHangover.adf
       build.py --regenerate   FIRST extract data/ from the original disk and
                               rewrite src/ from tools/maps/ (this destroys
                               manual changes in these files; src/loader.s is
                               written by hand and kept)
       build.py --previews     also write PNG previews of the pictures in
                               build/preview/

The sources are always assembled with "vasmm68k_mot -Fbin -devpac": the
Devpac compatibility mode of vasm, which also turns all optimisations off, so
the size of every instruction is the one written in the source (like Devpac
with OPT O-).  vasmm68k_mot is looked for in the PATH, or given by the
environment variable VASM.

The disk is a normal 880 KB disk of 80 cylinders of $2c00 bytes (2 sides x 11
sectors of 512 bytes).  Cylinders 0-2 hold the boot block, the loader and the
main program in clear.  The pictures, the music and the parts are stored on
whole cylinders, each long word XORed with $21051972; the trackloader of the
main program decrypts them.  Cylinder 40 holds the AmigaDOS root and bitmap
blocks, in clear.
"""
import hashlib
import os
import re
import shutil
import struct
import subprocess
import sys

TOOLS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TOOLS)
sys.path.insert(0, TOOLS)

ORIGINAL = "Scoopex-MentalHangover.adf"
BUILD = "build"
OUTPUT = BUILD + "/Scoopex-MentalHangover.adf"
CYLINDER = 0x2C00
CYLINDERS = 80
KEY = 0x21051972
MAIN_OFFSET = 0x41E             # main program on the disk: after the boot block and the loader
MAIN_LENGTH = 31076             # (MainEnd-MainCode) in src/loader.s

# source, binary, load address, length on the disk, map
PROGRAMS = [
    ("src/bootblock.s", "bootblock", 0x00000, 0x400, "bootblock"),
    ("src/main.s", "main", 0x0021E, MAIN_LENGTH, "main"),
    ("src/loader.s", "loader", 0x30000, None, None),
    ("src/part1_intro.s", "part1", 0x9000, 0x11C6C, "part1"),
    ("src/part2_filledbobs.s", "part2", 0x9000, 0x36D8, "part2"),
    ("src/part3_filledvectors.s", "part3", 0x9000, 0x2506, "part3"),
    ("src/part4_stencilvectors.s", "part4", 0x8000, 0x71D8, "part4"),
    ("src/part5_greetings.s", "part5", 0x9000, 0x2388, "part5"),
    ("src/part6_circletwist.s", "part6", 0x9000, 0x3248, "part6"),
    ("src/part7_address.s", "part7", 0x9000, 0x3476, "part7"),
    ("src/part8_perspective.s", "part8", 0x9000, 0x21BE, "part8"),
    ("src/part9_end.s", "part9", 0x9000, 0x1D40E, "part9"),
]

# first cylinder, number of cylinders, encrypted, files (what is left of the
# last cylinder is zero)
DISK = [
    (0, 3, False, ["build/bootblock.bin", "build/loader.bin", "data/leftovers/cyl0-2_tail.bin"]),
    (3, 3, True, ["data/gfx/title_352x168x4.raw"]),
    (6, 23, True, ["data/music/mod.madness_took_me", "data/leftovers/music_tail.bin"]),
    (29, 7, True, ["build/part1.bin", "data/leftovers/part1_tail.bin"]),
    (36, 2, True, ["build/part2.bin", "data/leftovers/part2_tail.bin"]),
    (38, 1, True, ["build/part3.bin"]),
    (39, 1, True, ["build/part5.bin"]),
    (40, 1, False, ["data/disk/rootblock.bin"]),
    (41, 3, True, ["build/part4.bin"]),
    (44, 2, True, ["build/part6.bin"]),
    (46, 2, True, ["build/part7.bin", "data/leftovers/part7_tail.bin"]),
    (48, 1, True, ["build/part8.bin", "data/leftovers/part8_tail.bin"]),
    (49, 11, True, ["build/part9.bin", "data/leftovers/part9_tail.bin"]),
    (60, 1, True, []),                          # written, never loaded
]

# data that is not in a source file: file, offset in its disk area, length
EXTRACT = {
    "data/gfx/title_352x168x4.raw": 29568,
    "data/music/mod.madness_took_me": 0x22F20,
    "data/disk/rootblock.bin": 0x400,
}

# previews: file, width, planes, interleaved, palette (binary, symbol, offset,
# step, count) or None for grey
PREVIEWS = [
    ("title_352x168x4", 352, 4, False, ("main", "TitlePalette", 0, 2, 15)),
    ("logo_mentalhangover_352x163x5", 352, 5, True, ("part1", "LogoPalette", 2, 2, 21)),
    ("textfont_2880x23x3", 2880, 3, True, ("main", "TextPalette", 0, 2, 7)),
    ("scrollfont_960x14x2", 960, 2, True, None),
    ("part4_tiles_holed_224x32x3", 224, 3, True, ("part4", "HoledPalette", 2, 2, 7)),
    ("part4_tiles_barrel_224x32x3", 224, 3, True, ("part4", "BarrelPalette", 2, 2, 7)),
    ("part4_tiles_pyramid_224x32x3", 224, 3, True, ("part4", "PyramidPalette", 2, 2, 7)),
    ("part4_tiles_cube_224x32x3", 224, 3, True, ("part4", "CubePalette", 2, 2, 7)),
    ("part4_tiles_twin_224x32x3", 224, 3, True, ("part4", "TwinPalette", 2, 2, 7)),
    ("part4_tiles_ship_224x32x3", 224, 3, True, ("part4", "ShipPalette", 2, 2, 7)),
    ("part4_tiles_ring_224x32x3", 224, 3, True, ("part4", "RingPalette", 2, 2, 7)),
    ("part6_mountain_352x200x1", 352, 1, True, None),
    ("part9_logo_320x87x4", 320, 4, True, ("part9", "Colours", 0, 2, 15)),
    ("part9_floor_352x112x1", 352, 1, True, None),
    ("part9_balls_6x960x32x4", 960, 4, True, ("part9", "BallCopCols", 6, 4, 15)),
    ("part9_ball_mask_960x32x1", 960, 1, True, None),
]
PREVIEW_LISTINGS = ("main", "part1", "part4", "part9")     # the programs holding the palettes


def path(name):
    return os.path.join(ROOT, name)


def read(name):
    with open(path(name), "rb") as f:
        return f.read()


def write(name, data):
    os.makedirs(os.path.dirname(path(name)), exist_ok=True)
    with open(path(name), "wb") as f:
        f.write(data)


def tool(name, *args):
    """Run one of the tools; return the last line it printed."""
    out = subprocess.run([sys.executable, os.path.join(TOOLS, name), *args], cwd=ROOT,
                         check=True, stdout=subprocess.PIPE, text=True).stdout
    return (out.strip().splitlines() or [""])[-1]


def crypt(data):
    """XOR each long word with the key (the same operation both ways)."""
    return b"".join(struct.pack(">I", struct.unpack_from(">I", data, i)[0] ^ KEY)
                    for i in range(0, len(data), 4))


def area(adf, first, count, encrypted):
    data = adf[first * CYLINDER:(first + count) * CYLINDER]
    return crypt(data) if encrypted else data


def boot_checksum(block):
    """The AmigaDOS boot block checksum: sum with carry, complemented."""
    s = 0
    for i in range(0, 1024, 4):
        if i != 4:
            s += struct.unpack_from(">I", block, i)[0]
            if s > 0xFFFFFFFF:
                s = (s & 0xFFFFFFFF) + 1
    return ~s & 0xFFFFFFFF


def regenerate():
    """Extract the data files and the binaries from the original disk, then
    disassemble every binary with its map."""
    adf = read(ORIGINAL)
    blobs = {}
    for first, count, encrypted, files in DISK:
        data = area(adf, first, count, encrypted)
        offset = 0
        for name in files:
            if name.startswith("build/"):
                prog = [p for p in PROGRAMS if "build/%s.bin" % p[1] == name][0]
                length = prog[3] if prog[1] != "loader" else MAIN_OFFSET - 0x400 + MAIN_LENGTH
            elif name in EXTRACT:
                length = EXTRACT[name]
            else:                               # a leftover: up to the last byte that is not 0
                rest = data[offset:].rstrip(b"\0")
                length = len(rest)
            blobs[name] = data[offset:offset + length]
            offset += length
    for name, data in blobs.items():
        if name.startswith("data/"):
            write(name, data)
            print("extracted %-36s %6d bytes" % (name, len(data)))
    originals = {"bootblock": blobs["build/bootblock.bin"],
                 "main": adf[MAIN_OFFSET:MAIN_OFFSET + MAIN_LENGTH]}
    for _, name, org, length, _ in PROGRAMS[3:]:
        originals[name] = blobs["build/%s.bin" % name][:length]
    for src, name, org, length, mapname in PROGRAMS:
        if mapname:
            write(BUILD + "/original/%s.bin" % name, originals[name])
            print(tool("disasm.py", BUILD + "/original/%s.bin" % name, "%x" % org,
                       "tools/maps/%s.map" % mapname, "."))


def find_vasm():
    vasm = os.environ.get("VASM") or shutil.which("vasmm68k_mot")
    if not vasm or not os.path.exists(vasm):
        raise SystemExit("vasmm68k_mot not found: put it in the PATH or set "
                         "VASM=/path/to/vasmm68k_mot")
    return vasm


def assemble(vasm, listings=()):
    """Assemble every program into build/ with vasm, and write the listing
    build/NAME.lst of the programs named in listings.  The order matters:
    src/loader.s includes build/main.bin."""
    for src, name, org, length, _ in PROGRAMS:
        out = BUILD + "/%s.bin" % name
        options = ["-L", BUILD + "/%s.lst" % name] if name in listings else []
        result = subprocess.run([vasm, "-quiet", "-Fbin", "-devpac", *options, "-o", out, src],
                                cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                text=True)
        # -devpac always prints "Total: 0 optimizations and 0 translations."
        messages = [l for l in result.stdout.splitlines() if l.strip() and
                    not l.startswith("Total: 0 optimizations and 0 translations")]
        if messages:
            print("\n".join(messages))
        if result.returncode:
            raise SystemExit("vasm failed on %s" % src)
        print("assembled %-30s %6d bytes" % (src, len(read(out))))
    boot = read(BUILD + "/bootblock.bin")
    if len(boot) != 1024:
        raise SystemExit("the boot block is %d bytes long, not 1024" % len(boot))
    stored = struct.unpack_from(">I", boot, 4)[0]
    if stored != boot_checksum(boot):
        raise SystemExit("wrong boot block checksum: $%08x, should be $%08x"
                         % (stored, boot_checksum(boot)))


def make_disk():
    adf = bytearray(CYLINDERS * CYLINDER)
    for first, count, encrypted, files in DISK:
        data = b"".join(read(name) for name in files)
        size = count * CYLINDER
        if len(data) > size:
            raise SystemExit("%s: %d bytes, more than %d cylinders" % (files, len(data), count))
        data += bytes(size - len(data))
        adf[first * CYLINDER:(first + count) * CYLINDER] = crypt(data) if encrypted else data
    write(OUTPUT, bytes(adf))
    return bytes(adf)


def listing_symbols(name):
    """The symbols of the vasm listing build/NAME.lst ("Symbols by name")."""
    text = read(BUILD + "/%s.lst" % name).decode("latin-1")
    table = text.split("Symbols by name:")[1].split("Symbols by value:")[0]
    return {m.group(1): int(m.group(2), 16)
            for m in re.finditer(r"^(\S+)\s+[A-Z]:([0-9A-Fa-f]+)\s*$", table, re.M)}


def previews():
    """PNG previews; the palettes are read from the binaries at the addresses
    of their labels, found in the vasm listings."""
    import planar2png
    symbols = {}
    for _, name, org, _, _ in PROGRAMS:
        if name in PREVIEW_LISTINGS:
            symbols[name] = (org, read(BUILD + "/%s.bin" % name), listing_symbols(name))
    for name, width, planes, interleaved, pal in PREVIEWS:
        raw = read("data/gfx/%s.raw" % name)
        if not interleaved:                     # one plane after the other: interleave
            row, plane = width // 8, len(raw) // planes
            raw = b"".join(raw[p * plane + y * row:p * plane + (y + 1) * row]
                           for y in range(plane // row) for p in range(planes))
        palette = None
        if pal:
            prog, label, offset, step, count = pal
            org, binary, syms = symbols[prog]
            at = syms[label] - org + offset
            palette = [0] + [struct.unpack_from(">H", binary, at + step * i)[0]
                             for i in range(count)]
            palette += [0] * ((1 << planes) - len(palette))
        write(BUILD + "/preview/%s.png" % name, planar2png.convert(raw, width, planes, palette))
    print("previews written in", BUILD + "/preview")


def main():
    if set(sys.argv[1:]) - {"--previews", "--regenerate"}:
        raise SystemExit(__doc__)
    vasm = find_vasm()
    os.makedirs(path(BUILD), exist_ok=True)
    if "--regenerate" in sys.argv:
        regenerate()
    print("assembler:", vasm)
    assemble(vasm, PREVIEW_LISTINGS if "--previews" in sys.argv else ())
    disk = make_disk()
    print("SHA-1 of %s: %s" % (OUTPUT, hashlib.sha1(disk).hexdigest()))
    if "--previews" in sys.argv:
        previews()
    if os.path.exists(path(ORIGINAL)):
        original = read(ORIGINAL)
        if disk == original:
            print("identical to %s: YES" % ORIGINAL)
        else:
            for c in range(CYLINDERS):
                if disk[c * CYLINDER:(c + 1) * CYLINDER] != original[c * CYLINDER:(c + 1) * CYLINDER]:
                    print("cylinder %d differs" % c)
            raise SystemExit("identical to %s: NO" % ORIGINAL)


if __name__ == "__main__":
    main()
