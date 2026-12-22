#!/usr/bin/env python3
"""Convert row-interleaved Amiga bitplanes to a PNG with a palette.

usage: planar2png.py <raw> <width> <planes> <out.png> [<palette>]
  <palette>  colours as 12 bit hex values separated by commas (default: grey)
"""
import struct
import sys
import zlib


def convert(raw, width, planes, palette=None):
    n = 1 << planes
    palette = palette or [i * 15 // (n - 1) * 0x111 for i in range(n)]
    row = width // 8
    height = len(raw) // (row * planes)
    out = bytearray()
    for y in range(height):
        out.append(0)
        lines = [raw[(y * planes + p) * row:(y * planes + p + 1) * row] for p in range(planes)]
        for x in range(width):
            out.append(sum((lines[p][x >> 3] >> (7 - (x & 7)) & 1) << p for p in range(planes)))
    rgb = b"".join(bytes((c >> 8 & 15) * 17 if k == 0 else (c >> 4 & 15) * 17 if k == 1
                         else (c & 15) * 17 for k in range(3)) for c in palette[:n])

    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 3, 0, 0, 0))
            + chunk(b"PLTE", rgb) + chunk(b"IDAT", zlib.compress(bytes(out), 9)) + chunk(b"IEND", b""))


if __name__ == "__main__":
    if len(sys.argv) not in (5, 6):
        raise SystemExit(__doc__)
    pal = [int(c, 16) for c in sys.argv[5].split(",")] if len(sys.argv) == 6 else None
    png = convert(open(sys.argv[1], "rb").read(), int(sys.argv[2]), int(sys.argv[3]), pal)
    open(sys.argv[4], "wb").write(png)
