#!/usr/bin/env python3
"""ByteKiller 1.x decruncher for single-hunk Amiga executables.

The decrunch stub at the start of the hunk is parsed (not executed) to find the
load address and the entry point, then the backwards LZ/Huffman-less bitstream
is unpacked.

usage: decrunch.py <packed executable> <output raw binary>
"""
import struct
import sys


def load_first_hunk(exe):
    """Return the contents of the first CODE/DATA hunk of an Amiga load file."""
    longs = lambda o, n=1: struct.unpack_from(">%dI" % n, exe, o)
    if longs(0)[0] != 0x3F3:
        raise SystemExit("not an AmigaDOS load file")
    o = 8                                   # no resident library names
    count, first, last = longs(o, 3)
    o += 12 + 4 * (last - first + 1)
    if longs(o)[0] & 0x3FFFFFFF not in (0x3E9, 0x3EA):
        raise SystemExit("first hunk is neither code nor data")
    size = longs(o + 4)[0] * 4
    return exe[o + 8:o + 8 + size]


class BitReader:
    """LSB-first reader walking backwards through longwords (as the 68000 does)."""

    def __init__(self, data, end, checksum):
        self.data, self.pos, self.check = data, end, checksum
        self.buf = self._next()

    def _next(self):
        self.pos -= 4
        v = struct.unpack_from(">I", self.data, self.pos)[0]
        self.check ^= v
        return v

    def bit(self):
        b = self.buf & 1
        self.buf >>= 1
        if self.buf == 0:                   # the sentinel bit has been shifted out
            v = self._next()
            b = v & 1
            self.buf = (v >> 1) | 0x80000000
        return b

    def bits(self, n):
        v = 0
        for _ in range(n):
            v = v << 1 | self.bit()
        return v


def decrunch(hunk):
    """Return (load address, entry point, unpacked data)."""
    # 43F9 = lea dest.l,a1     4EF9 = jmp entry.l     4E75 = last rts of stub
    dest = struct.unpack_from(">I", hunk, hunk.index(b"\x43\xf9") + 2)[0]
    entry = struct.unpack_from(">I", hunk, hunk.index(b"\x4e\xf9") + 2)[0]
    lea = hunk.index(b"\x41\xfa") + 2       # lea packed(pc),a0
    src = lea + struct.unpack_from(">h", hunk, lea)[0]
    packed, size, checksum = struct.unpack_from(">III", hunk, src)
    br = BitReader(hunk, src + 12 + packed, checksum)
    out = bytearray(size)
    p = size

    def literals(n):
        nonlocal p
        for _ in range(n):
            p -= 1
            out[p] = br.bits(8)

    def copy(n, offset):
        nonlocal p
        for _ in range(n):
            p -= 1
            out[p] = out[p + offset]

    while p > 0:
        if br.bit() == 0:
            if br.bit():
                copy(2, br.bits(8))                     # 01  + 8 bit offset
            else:
                literals(br.bits(3) + 1)                # 00  + 3 bit count
        else:
            k = br.bits(2)
            if k < 2:
                copy(k + 3, br.bits(9 + k))             # 100/101 + 9/10 bit offset
            elif k == 2:
                n = br.bits(8) + 1
                copy(n, br.bits(12))                    # 110 + count + 12 bit offset
            else:
                literals(br.bits(8) + 9)                # 111 + 8 bit count
    if br.check:
        raise SystemExit("checksum error: %08x" % br.check)
    return dest, entry, bytes(out)


if __name__ == "__main__":
    if len(sys.argv) != 3:
        raise SystemExit(__doc__)
    dest, entry, data = decrunch(load_first_hunk(open(sys.argv[1], "rb").read()))
    open(sys.argv[2], "wb").write(data)
    print("load=$%X end=$%X entry=$%X size=%d (checksum ok)"
          % (dest, dest + len(data), entry, len(data)))
