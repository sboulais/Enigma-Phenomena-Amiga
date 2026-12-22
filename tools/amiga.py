#!/usr/bin/env python3
"""Minimal Amiga 500 (PAL, OCS, 512 KB chip RAM) emulator.

68000, copper, blitter, bitplanes, sprites, vertical blank interrupt and the
left mouse button: just what a 1991 demo that owns the machine needs.  There is
no ROM, no disk and no sound (Paula register writes can be logged).

usage: amiga.py <program> [options]
  <program>            Amiga executable (hunk file) or raw binary
  --org ADDR           load address (raw binary, or where to put hunk 0)
  --entry ADDR         start address (default: load address)
  --frames N           number of 50 Hz frames to run
  --shot DIR           write PNG screenshots to DIR
  --every N            take one screenshot every N frames (default 50)
  --at A,B,C           take screenshots of these frames only
  --hash FILE          write one line per screenshot with a CRC of the picture
  --dump FILE          write the 512 KB memory image at the end
  --trace FILE         write the address of every instruction executed
  --click A,B          press the left mouse button during frames A to B
"""
import argparse
import os
import struct
import sys
import zlib

import cpu68k

RAM = cpu68k.RAM
LINE = 454                                  # CPU cycles per raster line
LINES = 313                                 # PAL long frames

DMACONR, VPOSR, VHPOSR = 0x002, 0x004, 0x006
INTENAR, INTREQR = 0x01C, 0x01E
COP1LC, COP2LC, COPJMP1, COPJMP2 = 0x080, 0x084, 0x088, 0x08A
DIWSTRT, DIWSTOP, DDFSTRT, DDFSTOP = 0x08E, 0x090, 0x092, 0x094
DMACON, INTENA, INTREQ = 0x096, 0x09A, 0x09C
BPL1PTH, BPLCON0, BPLCON1, BPLCON2 = 0x0E0, 0x100, 0x102, 0x104
BPL1MOD, BPL2MOD, SPR0PTH, SPR0POS, COLOR00 = 0x108, 0x10A, 0x120, 0x140, 0x180

VISIBLE = (0x1A, 0x138)                     # first and last displayed lines
LEFT, WIDTH = 0x60, 384                     # displayed low resolution columns


def png(path, width, height, rgb):
    """Write a 24 bit PNG."""
    raw = b"".join(b"\0" + rgb[y * width * 3:(y + 1) * width * 3] for y in range(height))

    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height,
                8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b""))


# one byte of bitplane data -> eight bytes, one per pixel
EXPAND = [bytes(b >> 7 - i & 1 for i in range(8)) for b in range(256)]


class Minterm(dict):
    """Cache of compiled blitter logic functions."""

    def __missing__(self, lf):
        terms = []
        for k in range(8):
            if lf >> k & 1:
                terms.append("&".join((n if k >> s & 1 else "(m^%s)" % n)
                                      for n, s in (("a", 2), ("b", 1), ("c", 0))))
        self[lf] = f = eval("lambda a,b,c,m: " + ("|".join("(%s)" % t for t in terms) or "0"))
        return f


MINTERM = Minterm()
MINTERM[0xF0] = lambda a, b, c, m: a
MINTERM[0xCA] = lambda a, b, c, m: a & b | c & (m ^ a)
MINTERM[0xFC] = lambda a, b, c, m: a | b
MINTERM[0xFE] = lambda a, b, c, m: a | b | c
MINTERM[0x5A] = lambda a, b, c, m: a ^ c
MINTERM[0x00] = lambda a, b, c, m: 0


class Amiga:
    def __init__(self):
        self.mem = bytearray(RAM)
        self.reg = [0] * 256                # custom registers, by word
        self.cpu = cpu68k.CPU(self.mem, self.hw_read, self.hw_write)
        self.pc = 0
        self.cyc = 0
        self.frame = 0
        self.line = 0
        self.line_start = 0
        self.blit_end = 0
        self.dmacon = self.intena = self.intreq = 0
        self.cop_pc = 0
        self.cop_state = "stop"
        self.button = False
        self.spr = [dict(armed=False, start=-1, stop=-1) for _ in range(8)]
        self.unknown = {}
        self.on_write = None                # optional hook(reg, value)
        self.render = False
        self.picture = None
        self.events = []
        self.blits = 0
        self.cia = 0xFF

    # -- CPU side of the custom chips -----------------------------------------
    def hw_read(self, a, size):
        if a & 0xFFF000 == 0xDFF000:
            v = self.read_reg(a & 0x1FE)
            if size == 1:
                return v >> 8 if not a & 1 else v & 255
            return v
        if a == 0xBFE001:
            return self.cia & (0xBF if self.button else 0xFF)
        self.unknown[a] = self.unknown.get(a, 0) + 1
        return 0

    def read_reg(self, r):
        now = self.cpu.S[0]
        if r == DMACONR:
            return self.dmacon | (0x4000 if now < self.blit_end else 0)
        if r in (VPOSR, VHPOSR):
            t = now - self.line_start
            line, h = self.line, t // 2
            while h >= LINE // 2:
                line, h = line + 1, h - LINE // 2
            line %= LINES
            return 0x8000 | line >> 8 if r == VPOSR else (line & 255) << 8 | h
        if r == INTENAR:
            return self.intena
        if r == INTREQR:
            return self.intreq
        self.unknown[0xDFF000 + r] = self.unknown.get(0xDFF000 + r, 0) + 1
        return 0

    def hw_write(self, a, size, v):
        if a & 0xFFF000 == 0xDFF000:
            if size == 1:
                v |= v << 8
            self.write_reg(a & 0x1FE, v)
        elif a == 0xBFE001:
            self.cia = v | 0xC0
        else:
            self.unknown[a] = self.unknown.get(a, 0) + 1

    def write_reg(self, r, v):
        if self.on_write:
            self.on_write(r, v)
        if r == DMACON:
            if v & 0x8000:
                self.dmacon |= v & 0x07FF
            else:
                self.dmacon &= ~v & 0x07FF
        elif r == INTENA:
            self.intena = self.intena | v & 0x7FFF if v & 0x8000 else self.intena & ~v
        elif r == INTREQ:
            self.intreq = self.intreq | v & 0x7FFF if v & 0x8000 else self.intreq & ~v
        else:
            self.reg[r >> 1] = v
            if r == 0x058:
                self.blit(v)
            elif r == COPJMP1:
                self.cop_pc, self.cop_state = self.ptr(COP1LC), "run"
            elif r == COPJMP2:
                self.cop_pc, self.cop_state = self.ptr(COP2LC), "run"
            elif SPR0POS <= r < COLOR00:
                s = self.spr[r - SPR0POS >> 3]
                if r & 6 == 2:
                    s["armed"] = False
                elif r & 6 == 4:
                    s["armed"] = True

    def ptr(self, r):
        return (self.reg[r >> 1] << 16 | self.reg[(r >> 1) + 1]) & (RAM - 2)

    def setptr(self, r, v):
        self.reg[r >> 1], self.reg[(r >> 1) + 1] = v >> 16 & 7, v & 0xFFFF

    # -- blitter ---------------------------------------------------------------
    def blit(self, size):
        R = self.reg
        w, h = size & 63 or 64, size >> 6 or 1024
        con0, con1 = R[0x20], R[0x21]
        self.blits += 1
        if con1 & 1:
            self.blit_line(h, con0, con1)
            ccks = 8 * h
        else:
            self.blit_area(w, h, con0, con1)
            use = con0 >> 8 & 15
            per = {0: 1, 1: 1, 2: 1, 3: 1, 4: 2, 5: 3, 6: 2, 7: 3, 8: 1, 9: 1, 10: 2,
                   11: 2, 12: 2, 13: 3, 14: 3, 15: 4}[use]
            if con1 & 0x18 and not use & 2:
                per = max(per, 3)
            ccks = per * 2 * w * h // 2 * 2 if per > 1 else 2 * w * h
        self.blit_end = max(self.cpu.S[0], self.blit_end) + 2 * ccks

    def blit_area(self, w, h, con0, con1):
        R, M = self.reg, self.mem
        desc = con1 & 2
        ua, ub, uc, ud = con0 & 0x800, con0 & 0x400, con0 & 0x200, con0 & 0x100
        ash, bsh = con0 >> 12, con1 >> 12
        f = MINTERM[con0 & 255]
        nb, bits = w * 2, w * 16
        full = (1 << bits) - 1
        sgn = -1 if desc else 1
        pa, pb, pc, pd = self.ptr(0x50), self.ptr(0x4C), self.ptr(0x48), self.ptr(0x54)
        ma, mb, mc, md = [sgn * (nb + ((R[r] ^ 0x8000) - 0x8000 & ~1))
                          for r in (0x32, 0x31, 0x30, 0x33)]
        back = nb - 2 if desc else 0
        fwm, lwm = R[0x22], R[0x23]
        if w == 1:
            mask = fwm & lwm
        elif desc:
            mask = full ^ (0xFFFF ^ fwm) ^ (0xFFFF ^ lwm) << bits - 16
        else:
            mask = full ^ (0xFFFF ^ lwm) ^ (0xFFFF ^ fwm) << bits - 16
        rep = full // 0xFFFF
        da, db, dc = R[0x3A] * rep, R[0x39] * rep, R[0x38] * rep
        olda = oldb = 0
        fill, fci = con1 & 0x18, con1 >> 2 & 1
        frm = int.from_bytes
        if not (fill or ua or ub or uc) and con0 & 255 == 0 and ud and not desc:
            zero = bytes(nb)
            for _ in range(h):              # plain clear
                M[pd:pd + nb] = zero
                pd += ma * 0 + md
            self.setptr(0x54, pd)
            return
        b = db
        if not ub and bsh:
            b = db                          # constant data: the shift is a rotation
        for _ in range(h):
            a = frm(M[pa - back:pa - back + nb], "big") if ua else da
            a &= mask
            if ash:
                if desc:
                    a, olda = (a << 16 | olda) << ash >> 16 & full, a >> bits - 16
                else:
                    a, olda = (olda << bits | a) >> ash & full, a & 0xFFFF
            if ub:
                b = frm(M[pb - back:pb - back + nb], "big")
                if bsh:
                    if desc:
                        b, oldb = (b << 16 | oldb) << bsh >> 16 & full, b >> bits - 16
                    else:
                        b, oldb = (oldb << bits | b) >> bsh & full, b & 0xFFFF
                pb += mb
            c = frm(M[pc - back:pc - back + nb], "big") if uc else dc
            d = f(a, b, c, full)
            if fill:
                p, s = d, 1
                while s < bits:
                    p ^= p << s
                    s *= 2
                p &= full
                if fci:
                    p ^= full
                d = p | d if con1 & 8 else p
            if ud:
                M[pd - back:pd - back + nb] = d.to_bytes(nb, "big")
                pd += md
            pa += ma
            pc += mc
        if ua:
            self.setptr(0x50, pa)
        if ub:
            self.setptr(0x4C, pb)
        if uc:
            self.setptr(0x48, pc)
        if ud:
            self.setptr(0x54, pd)

    def blit_line(self, n, con0, con1):
        R, M = self.reg, self.mem
        sh = con0 >> 12
        lf = con0 & 255
        apt = (R[0x29] ^ 0x8000) - 0x8000
        amod, bmod = (R[0x32] ^ 0x8000) - 0x8000, (R[0x31] ^ 0x8000) - 0x8000
        cmod = (R[0x30] ^ 0x8000) - 0x8000
        p = self.ptr(0x48)
        sign, sing = con1 & 0x40, con1 & 2
        adat = R[0x3A] & R[0x22]
        bdat = R[0x39]
        bsh = con1 >> 12
        bdat = (bdat >> bsh | bdat << 16 - bsh) & 0xFFFF
        sud, sul, aul = con1 & 0x10, con1 & 8, con1 & 4
        f = MINTERM[lf]
        onedot = False
        for _ in range(n):
            if not (sing and onedot):
                q = p & RAM - 2
                c = M[q] << 8 | M[q + 1]
                d = f(adat >> sh, 0xFFFF if bdat & 1 else 0, c, 0xFFFF)
                M[q], M[q + 1] = d >> 8, d & 255
            onedot = True
            bdat = bdat << 1 & 0xFFFF | bdat >> 15
            dx = dy = 0
            if not sign:
                if sud:
                    dy = -1 if sul else 1
                else:
                    dx = -1 if sul else 1
                apt += amod
            else:
                apt += bmod
            if sud:
                dx = -1 if aul else 1
            else:
                dy = -1 if aul else 1
            sign = apt < 0
            if dx > 0:
                sh += 1
                if sh == 16:
                    sh, p = 0, p + 2
            elif dx < 0:
                sh -= 1
                if sh < 0:
                    sh, p = 15, p - 2
            if dy:
                p += cmod * dy
                onedot = False
        self.setptr(0x48, p)
        self.setptr(0x54, p)

    # -- copper ----------------------------------------------------------------
    def copper(self, line):
        """Run the copper for one raster line; register writes are applied at
        once except colours and bitplane control, which are queued with their
        horizontal position for the renderer."""
        if self.cop_state == "stop" or self.dmacon & 0x280 != 0x280:
            return
        M, h = self.mem, 0
        while h < 0xE0:
            pc = self.cop_pc
            if pc >= RAM - 3:
                self.cop_state = "stop"
                return
            w1, w2 = M[pc] << 8 | M[pc + 1], M[pc + 2] << 8 | M[pc + 3]
            if not w1 & 1:                                      # MOVE
                r = w1 & 0x1FE
                if r < 0x80:                                    # COPCON is never set
                    self.cop_state = "stop"
                    return
                self.cop_pc = pc + 4
                h += 4
                if self.render and (r >= COLOR00 or r in (BPLCON0, BPLCON1)
                                    or SPR0POS <= r < COLOR00):
                    self.events.append((h, r, w2))
                self.write_reg(r, w2)
                continue
            vp, hp, ve, he = w1 >> 8, w1 & 0xFE, w2 >> 8 & 0x7F | 0x80, w2 & 0xFE
            v = line & 255
            if w2 & 1:                                          # SKIP
                self.cop_pc = pc + 4
                h += 4
                if (v & ve, h & he) >= (vp & ve, hp & he):
                    self.cop_pc += 4
                continue
            if (v & ve) < (vp & ve):
                return
            if (v & ve) == (vp & ve):
                while (h & he) < (hp & he):
                    h += 2
                    if h >= 0xE2:
                        return
            self.cop_pc = pc + 4
            h += 2
            if w1 == 0xFFFF and w2 == 0xFFFE:
                self.cop_state = "stop"

    # -- sprites and bitplanes ---------------------------------------------------
    def sprite_dma(self, line):
        if self.dmacon & 0x220 != 0x220 or line < 25:
            return
        M, R = self.mem, self.reg
        for n, s in enumerate(self.spr):
            pr = SPR0PTH + 4 * n
            p = self.ptr(pr)
            base = SPR0POS + 8 * n >> 1
            if line == 25 or line == s["stop"]:
                pos, ctl = M[p] << 8 | M[p + 1], M[p + 2] << 8 | M[p + 3]
                R[base], R[base + 1] = pos, ctl
                s["armed"] = False
                s["start"] = pos >> 8 | (ctl & 4) << 6
                s["stop"] = ctl >> 8 | (ctl & 2) << 7
                self.setptr(pr, p + 4)
            elif s["start"] <= line < s["stop"]:
                R[base + 2], R[base + 3] = M[p] << 8 | M[p + 1], M[p + 2] << 8 | M[p + 3]
                s["armed"] = True
                self.setptr(pr, p + 4)

    def bitplanes(self, line, draw):
        """Fetch one line of bitplane data; returns the colour index of each
        of the 512 low resolution positions of the line, or None."""
        R = self.reg
        con0 = R[BPLCON0 >> 1]
        planes = min(con0 >> 12 & 7, 6)
        ds, de = R[DIWSTRT >> 1], R[DIWSTOP >> 1]
        top, bottom = ds >> 8, de >> 8 | (0 if de & 0x8000 else 0x100)
        if not planes or self.dmacon & 0x300 != 0x300 or not top <= line < bottom:
            return None
        start, stop = R[DDFSTRT >> 1] & 0xFC, R[DDFSTOP >> 1] & 0xFC
        words = (stop - start >> 3) + 1
        if words <= 0:
            return None
        acc = 0
        delay = R[BPLCON1 >> 1]
        for n in range(planes):
            p = self.ptr(BPL1PTH + 4 * n)
            if draw:
                row = self.mem[p:p + words * 2].ljust(words * 2, b"\0")
                px = int.from_bytes(b"".join([EXPAND[b] for b in row]), "big")
                # pixel x = 2 * ddfstrt + 17 + scroll
                x = 2 * start + 17 + (delay >> 4 if n & 1 else delay & 15)
                acc |= px << 8 * (512 - x - words * 16) << n
            m = R[(BPL2MOD if n & 1 else BPL1MOD) >> 1]
            self.setptr(BPL1PTH + 4 * n, p + words * 2 + ((m ^ 0x8000) - 0x8000 & ~1))
        if not draw:
            return None
        out = bytearray((acc & (1 << 4096) - 1).to_bytes(512, "big"))
        left, right = ds & 255, de & 255 | 0x100
        out[:left] = bytes(left)
        out[right:] = bytes(512 - right)
        return out

    def draw_line(self, line, palette, spr_before):
        """Render one line from the events recorded by the copper."""
        R = self.reg
        px = self.bitplanes(line, True) or bytearray(512)
        order = R[BPLCON2 >> 1]
        for n in range(7, -1, -1):
            # sprite registers may be rewritten by the copper during the line
            s = self.spr[n]
            b = SPR0POS + 8 * n >> 1
            if not s["armed"]:
                continue
            x = (R[b] & 255) << 1 | R[b + 1] & 1
            da, dbb = R[b + 2], R[b + 3]
            front = n >> 1 < (order >> 3 & 7)
            if n & 1 and R[b + 1] & 0x80:
                continue                            # drawn with its even partner
            att = not n & 1 and R[b + 5] & 0x80 and self.spr[n + 1]["armed"]
            for i in range(16):
                c = (da >> 15 - i & 1) | (dbb >> 15 - i & 1) << 1
                if att:
                    c |= (R[b + 6] >> 15 - i & 1) << 2 | (R[b + 7] >> 15 - i & 1) << 3
                    col = 16 + c
                else:
                    col = 16 + (n >> 1) * 4 + c
                q = x + i + 1
                if c and q < 512 and (front or not px[q]):
                    ds, de = R[DIWSTRT >> 1] & 255, R[DIWSTOP >> 1] & 255 | 0x100
                    if ds <= q < de:
                        px[q] = col
        ev = [(2 * h + 4, r, v) for h, r, v in self.events if r >= COLOR00]
        out = bytearray()
        x = LEFT
        for ex, r, v in ev + [(LEFT + WIDTH, 0, 0)]:
            ex = min(max(ex, x), LEFT + WIDTH)
            if ex > x:
                out += b"".join([palette[c] for c in px[x:ex]])
                x = ex
            if r:
                palette[r - COLOR00 >> 1] = bytes(
                    ((v >> 8 & 15) * 17, (v >> 4 & 15) * 17, (v & 15) * 17))
        return out

    # -- frame loop ----------------------------------------------------------------
    def run_frame(self, render=False):
        """Emulate one video frame; returns RGB data if render is set."""
        self.render = render
        rows = []
        pal = [bytes(((v >> 8 & 15) * 17, (v >> 4 & 15) * 17, (v & 15) * 17))
               for v in self.reg[COLOR00 >> 1:(COLOR00 >> 1) + 32]]
        for line in range(LINES):
            self.line = line
            if line == 0:
                self.intreq |= 0x20
                self.cop_pc, self.cop_state = self.ptr(COP1LC), "run"
            self.events = []
            self.sprite_dma(line)
            self.copper(line)
            if render and VISIBLE[0] <= line < VISIBLE[1]:
                rows.append(self.draw_line(line, pal, None))
            else:
                self.bitplanes(line, False)
                if render:
                    for h, r, v in self.events:
                        if r >= COLOR00:
                            pal[r - COLOR00 >> 1] = bytes(
                                ((v >> 8 & 15) * 17, (v >> 4 & 15) * 17, (v & 15) * 17))
            end = self.line_start + LINE
            while self.cyc < end:
                if self.intreq & self.intena & 0x70 and self.intena & 0x4000:
                    npc = self.cpu.interrupt(3, self.pc)
                    if npc is not None:
                        self.pc = npc
                        self.cyc += 44
                        # run the handler line by line like everything else
                self.pc, self.cyc = self.cpu.run(self.pc, self.cyc, end)
            self.line_start = end
        self.frame += 1
        return b"".join(rows) if render else None


def load_hunks(exe, org):
    """Relocating loader; returns (list of (address, data), entry)."""
    pos = 0

    def long():
        nonlocal pos
        pos += 4
        return struct.unpack_from(">I", exe, pos - 4)[0]
    if long() != 0x3F3:
        raise SystemExit("not a load file")
    while long():
        pass
    n, first, last = long(), long(), long()
    sizes = [(long() & 0x3FFFFFFF) * 4 for _ in range(n)]
    base, a = [], org
    for s in sizes:
        base.append(a)
        a += s + 8
    seg = [(b, bytearray(s)) for b, s in zip(base, sizes)]
    k = 0
    while pos < len(exe) and k < n:
        t = long() & 0x3FFFFFFF
        if t in (0x3E9, 0x3EA):
            size = long() * 4
            seg[k][1][:size] = exe[pos:pos + size]
            pos += size
        elif t == 0x3EB:
            long()
        elif t == 0x3EC:
            c = long()
            while c:
                h = long()
                for _ in range(c):
                    o = long()
                    v = struct.unpack_from(">I", seg[k][1], o)[0] + base[h]
                    struct.pack_into(">I", seg[k][1], o, v & 0xFFFFFFFF)
                c = long()
        elif t == 0x3F0:                                    # symbols
            c = long()
            while c:
                pos += (c & 0xFFFFFF) * 4 + 4
                c = long()
        elif t == 0x3F2:
            k += 1
        else:
            raise SystemExit("hunk type %x not supported" % t)
    return seg, base[0]


def boot(path, org=None, entry=None):
    """Return an Amiga with the program loaded, as left by the boot ROM."""
    a = Amiga()
    data = open(path, "rb").read()
    if data[:4] == b"\0\0\x03\xf3":
        segs, start = load_hunks(data, org if org is not None else 0x10000)
    else:
        segs, start = [(org, data)], org
    for at, d in segs:
        a.mem[at:at + len(d)] = d
    a.pc = entry if entry is not None else start
    a.cpu.R[15] = 0x01F00                    # user stack
    a.cpu.other_sp = 0x00700                 # supervisor stack
    a.cpu.w32(0x01F00, 0x400)
    a.cpu.w16(0x400, 0x60FE)                 # "return to DOS": bra *
    a.cpu.w32(4, 0x800)                      # fake exec.library: Forbid() = rts
    a.cpu.w16(0x800 - 132, 0x4E75)
    a.dmacon = 0x03F0
    a.intena = 0x4000
    # Kickstart leaves COP1LC pointing to its "copinit" list, which ends with a
    # COPJMP2 strobe.  Egregious relies on it: it only ever writes COP2LC.
    a.mem[0x500:0x508] = bytes.fromhex("008a0000fffffffe")
    a.mem[0x510:0x514] = b"\xff\xff\xff\xfe"
    a.setptr(COP1LC, 0x500)
    a.setptr(COP2LC, 0x510)
    # The first vector part also assumes the OS left the blitter masks open.
    a.reg[0x22] = a.reg[0x23] = 0xFFFF      # BLTAFWM, BLTALWM
    return a


def main():
    num = lambda s: int(s.replace("$", "0x"), 0)
    p = argparse.ArgumentParser(usage=__doc__)
    p.add_argument("program")
    p.add_argument("--org", type=num)
    p.add_argument("--entry", type=num)
    p.add_argument("--frames", type=int, default=500)
    p.add_argument("--shot")
    p.add_argument("--every", type=int, default=50)
    p.add_argument("--at")
    p.add_argument("--hash")
    p.add_argument("--dump")
    p.add_argument("--trace")
    p.add_argument("--click")
    o = p.parse_args()
    m = boot(o.program, o.org, o.entry)
    at = {int(x) for x in o.at.split(",")} if o.at else None
    click = [int(x) for x in o.click.split(",")] if o.click else (1, 0)
    if o.shot:
        os.makedirs(o.shot, exist_ok=True)
    hashes = open(o.hash, "w") if o.hash else None
    height = VISIBLE[1] - VISIBLE[0]
    try:
        for f in range(o.frames):
            m.button = click[0] <= f <= click[1]
            want = (f in at) if at else f % o.every == 0
            rgb = m.run_frame(want and bool(o.shot or hashes))
            if rgb:
                if hashes:
                    print(f, "%08x" % zlib.crc32(rgb), file=hashes, flush=True)
                if o.shot:
                    png("%s/%06d.png" % (o.shot, f), WIDTH, height, rgb)
    finally:
        print("frame %d, pc=$%x, %d blits, %d blocks" % (m.frame, m.pc, m.blits, len(m.cpu.cache)))
        if m.unknown:
            print("unmapped accesses:", {hex(k): v for k, v in list(m.unknown.items())[:20]})
        if m.cpu.smc:
            print("self modified code:", " ".join("%x" % x for x in sorted(m.cpu.smc)))
        if o.dump:
            open(o.dump, "wb").write(m.mem)
        if o.trace:
            with open(o.trace, "w") as t:
                for x in sorted(m.cpu.insns):
                    print("%x" % x, file=t)


if __name__ == "__main__":
    main()
