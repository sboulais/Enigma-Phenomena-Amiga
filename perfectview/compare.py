#!/usr/bin/env python3
"""Compare the pictures from pv with the ones on the Enigma disk.

    python3 compare.py enigma.raw [diff.png]

Counts the pixels that show exactly the same colour on the screen, for every
picture and for sky, ground and worm. Fails if one picture is below 95 %.
diff.png gets one row per picture: original, ours, difference."""
import struct
import sys
import zlib
from pathlib import Path

W, H, N, GOAL = 320, 150, 8, 95.0
SIZE = W // 8 * H * 6
ORIGINAL = Path(__file__).resolve().parent.parent / "src/gfx/part9_fractal_320x150x6x8.raw"
PALETTE = [0x000, 0x500, 0xa00, 0xf00, 0x050, 0x0a0, 0x0f0, 0x005,
           0x00a, 0x00f, 0x550, 0xaa0, 0xff0, 0x555, 0xaaa, 0xfff]


def picture(data):
    """Six bitplanes in HAM -> rows of (r, g, b), 0-15"""
    rows = []
    for y in range(H):
        row, (r, g, b) = [], (0, 0, 0)
        for x in range(W):
            at, bit = y * W // 8 + x // 8, 7 - x % 8
            v = sum((data[p * W // 8 * H + at] >> bit & 1) << p for p in range(6))
            n = v & 15
            if v < 16:
                r, g, b = PALETTE[n] >> 8, PALETTE[n] >> 4 & 15, PALETTE[n] & 15
            elif v < 32:
                b = n
            elif v < 48:
                r = n
            else:
                g = n
            row.append((r, g, b))
        rows.append(row)
    return rows


def zone(y, c):
    """Which part of the ORIGINAL picture is this?"""
    if c[1] > c[2]:
        return "worm"
    return "sky" if y < 62 else "ground"


def png(name, rows):
    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    raw = b"".join(b"\0" + bytes(v for c in r for v in c) for r in rows)
    Path(name).write_bytes(b"\x89PNG\r\n\x1a\n"
                           + chunk(b"IHDR", struct.pack(">IIBBBBB", len(rows[0]), len(rows), 8, 2, 0, 0, 0))
                           + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def main():
    if len(sys.argv) not in (2, 3):
        sys.exit(__doc__)
    ours, orig = Path(sys.argv[1]).read_bytes(), ORIGINAL.read_bytes()
    if len(ours) != SIZE * N or len(orig) != SIZE * N:
        sys.exit(f"wrong size: {len(ours)} and {len(orig)} bytes, expected {SIZE * N}")
    total = {z: [0, 0] for z in ("sky", "ground", "worm")}
    low, good, image = 100.0, 0, []
    print("picture   exact     sky  ground    worm")
    for i in range(N):
        a = picture(orig[i * SIZE:(i + 1) * SIZE])
        b = picture(ours[i * SIZE:(i + 1) * SIZE])
        here = {z: [0, 0] for z in total}
        for y in range(H):
            for p, q in zip(a[y], b[y]):
                n = here[zone(y, p)]
                n[0] += p == q
                n[1] += 1
            image.append([tuple(v * 17 for v in c) for c in a[y] + b[y]]
                         + [(0, 0, 0) if p == q else tuple(60 + abs(u - v) * 13 for u, v in zip(p, q))
                            for p, q in zip(a[y], b[y])])
        for z in total:
            total[z][0] += here[z][0]
            total[z][1] += here[z][1]
        n = sum(v[0] for v in here.values())
        good += n
        low = min(low, 100 * n / (W * H))
        print(f"{i:7}  {100 * n / (W * H):6.2f}  " + "  ".join(f"{100 * u / v:6.2f}" for u, v in here.values()))
    print(f"    all  {100 * good / (W * H * N):6.2f}  " + "  ".join(f"{100 * u / v:6.2f}" for u, v in total.values()))
    same = sum(a == b for a, b in zip(ours, orig))
    print(f"identical bytes in the file: {100 * same / len(orig):.2f} %")
    if len(sys.argv) == 3:
        png(sys.argv[2], image)
    print("OK" if low >= GOAL else "NOT GOOD ENOUGH", f"- worst picture {low:.2f} %, goal {GOAL} %")
    return low < GOAL


if __name__ == "__main__":
    sys.exit(main())
