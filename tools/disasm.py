#!/usr/bin/env python3
"""Symbolic 68000 disassembler driven by an annotation file.

The annotation file (tools/maps/*.map) names the routines, variables, tables
and pictures of one binary and tells which output file each address range goes
to.  Code is discovered by recursive descent from the entry points; anything
the trace reaches but the map describes as data (or the reverse) is reported as
an error, so the result is a complete and consistent description of the binary.
Addresses that are referenced but have no name in the map get an automatic one
(lXXXX for code, or Label+offset for data) and are listed in the report.

Map syntax (addresses in hexadecimal):
  output PATH                 main source file written for this binary
  title TEXT                  one line description printed in its header
  include PATH                include directive emitted before the code
  entry A                     extra start address for the code tracer
  file A PATH | title         following output goes to PATH (included by the main file)
  sub A PATH | title          nested file, until the matching 'endsub A'
  endsub A
  equ NAME VALUE [LO HI] | c  absolute address, optionally only valid for code in LO-HI
  const NAME VALUE | c        plain constant emitted in the header (no symbolisation)
  fields LO HI aN o=name...   names for displacements off address register aN
                              (with no names: aN is not the custom chip base there)
  word A TEXT                 source text of the data or operand word at A
  copgen LO HI                these routines write copper lists: show the registers
  noref A...                  the immediate of the instruction at A is not an address
  stop A...                   the instruction at A does not return (TRAP, ...)
  smc A NAME | c              A is an operand patched by the program: NAME equ *+n
                              is written before its instruction
  expr VALUE TEXT             write address VALUE as TEXT
  rept A N                    the instruction at A is repeated N times: REPT/ENDR
  A NAME TYPE [args] | c      label; TYPE: code w sw b sb l p zero fill cop txt str asc
                              cmd bin (NAME "-": no label)
                                w/sw/b/sb/l [n]  numbers (signed), n per line
                                fill [w|b|l]     DCB of one repeated value
                                asc [stop]       zero-terminated texts (or ended by stop)
                                cmd c=n $hh=n    text with commands: character c (or
                                                 code $hh) is followed by n parameters
                                bin PATH         INCBIN of a file written by disasm.py
  # text                      block comment printed before the next label
  A ; text                    comment at the end of the line at A
  A # text                    comment line before the instruction at A

usage: disasm.py <raw binary> <load address> <map file> <output directory>
"""
import bisect
import os
import struct
import sys

import m68k

REG = {0x000: "BLTDDAT", 0x002: "DMACONR", 0x004: "VPOSR", 0x006: "VHPOSR", 0x008: "DSKDATR",
       0x00A: "JOY0DAT", 0x00C: "JOY1DAT", 0x00E: "CLXDAT", 0x010: "ADKCONR",
       0x012: "POT0DAT", 0x014: "POT1DAT", 0x016: "POTGOR", 0x018: "SERDATR",
       0x01A: "DSKBYTR", 0x01C: "INTENAR", 0x01E: "INTREQR", 0x020: "DSKPTH", 0x022: "DSKPTL",
       0x024: "DSKLEN", 0x02A: "VPOSW", 0x02C: "VHPOSW", 0x02E: "COPCON", 0x034: "POTGO",
       0x040: "BLTCON0", 0x042: "BLTCON1", 0x044: "BLTAFWM", 0x046: "BLTALWM",
       0x048: "BLTCPTH", 0x04A: "BLTCPTL", 0x04C: "BLTBPTH", 0x04E: "BLTBPTL",
       0x050: "BLTAPTH", 0x052: "BLTAPTL", 0x054: "BLTDPTH", 0x056: "BLTDPTL",
       0x058: "BLTSIZE", 0x060: "BLTCMOD", 0x062: "BLTBMOD", 0x064: "BLTAMOD",
       0x066: "BLTDMOD", 0x070: "BLTCDAT", 0x072: "BLTBDAT", 0x074: "BLTADAT",
       0x07E: "DSKSYNC",
       0x080: "COP1LCH", 0x082: "COP1LCL", 0x084: "COP2LCH", 0x086: "COP2LCL",
       0x088: "COPJMP1", 0x08A: "COPJMP2", 0x08E: "DIWSTRT", 0x090: "DIWSTOP",
       0x092: "DDFSTRT", 0x094: "DDFSTOP", 0x096: "DMACON", 0x098: "CLXCON",
       0x09A: "INTENA", 0x09C: "INTREQ", 0x09E: "ADKCON",
       0x100: "BPLCON0", 0x102: "BPLCON1", 0x104: "BPLCON2", 0x108: "BPL1MOD", 0x10A: "BPL2MOD"}
for _i in range(4):
    for _o, _n in ((0, "LCH"), (2, "LCL"), (4, "LEN"), (6, "PER"), (8, "VOL"), (10, "DAT")):
        REG[0xA0 + 16 * _i + _o] = "AUD%d%s" % (_i, _n)
for _i in range(6):
    REG[0xE0 + 4 * _i], REG[0xE2 + 4 * _i] = "BPL%dPTH" % (_i + 1), "BPL%dPTL" % (_i + 1)
    REG[0x110 + 2 * _i] = "BPL%dDAT" % (_i + 1)
for _i in range(8):
    REG[0x120 + 4 * _i], REG[0x122 + 4 * _i] = "SPR%dPTH" % _i, "SPR%dPTL" % _i
    for _o, _n in ((0, "POS"), (2, "CTL"), (4, "DATA"), (6, "DATB")):
        REG[0x140 + 8 * _i + _o] = "SPR%d%s" % (_i, _n)
for _i in range(32):
    REG[0x180 + 2 * _i] = "COLOR%02d" % _i
# a long access to the high word of a pointer pair reads better without the H
LONGREG = {r: n[:-1] for r, n in REG.items() if n.endswith("LCH") or n.endswith("PTH")}

DMABITS = ["AUD0", "AUD1", "AUD2", "AUD3", "DISK", "SPRITE", "BLITTER", "COPPER", "BITPLANE",
           "MASTER", "BLITHOG"]
INTBITS = ["TBE", "DSKBLK", "SOFT", "PORTS", "COPER", "VERTB", "BLIT", "AUD0", "AUD1", "AUD2",
           "AUD3", "RBF", "DSKSYN", "EXTER", "INTEN"]
CIA = {0xBFE001: "CIAAPRA", 0xBFD100: "CIABPRB", 0xBFEC01: "CIAASDR", 0xBFED01: "CIAAICR",
       0xBFEE01: "CIAACRA", 0xBFD000: "CIABPRA", 0xBFDD00: "CIABICR"}


def blit_comment(con0):
    use = "".join(c for i, c in enumerate("ABCD") if con0 >> 11 - i & 1)
    lf = con0 & 255
    name = {0xF0: "D=A", 0xFC: "D=A OR B", 0xFE: "D=A OR B OR C", 0xCA: "D=AB OR (NOT A)C",
            0x00: "D=0 (clear)", 0x5A: "D=A XOR C", 0x4A: "line, XOR", 0xC0: "D=A AND B",
            0xF2: "D=A OR (NOT B)C", 0xCC: "D=B", 0xAA: "D=C", 0x0A: "D=(NOT A)C",
            0xEA: "D=AB OR C", 0xFA: "D=A OR C", 0xCE: "line, OR", 0x3A: "D=A XOR C"
            }.get(lf, "minterm $%02x" % lf)
    sh = " A>>%d" % (con0 >> 12) if con0 >> 12 else ""
    return "channels %s, %s%s" % (use or "none", name, sh)


def n_tabs(name, column=16):
    """Number of tabs between a name and the given column."""
    return max(1, (column - len(name) + 7) // 8)


def reg_comment(r, v):
    """Explain an immediate value written to a custom register."""
    if r == 0x096:
        bits = [n for i, n in enumerate(DMABITS) if v >> i & 1]
        return ("enable " if v & 0x8000 else "disable ") + \
            ("all" if v & 0x7FFF == 0x7FFF else "+".join(bits))
    if r in (0x09A, 0x09C):
        bits = [n for i, n in enumerate(INTBITS) if v >> i & 1]
        what = "interrupts" if r == 0x09A else "clear requests"
        if v & 0x8000:
            what = "enable" if r == 0x09A else "request"
        return "%s %s" % (what, "all" if v & 0x7FFF == 0x7FFF else "+".join(bits))
    if r == 0x040:
        return blit_comment(v)
    if r == 0x058:
        return "%d lines x %d words" % (v >> 6 or 1024, v & 63 or 64)
    if r == 0x100:
        return "%d bitplanes%s" % (v >> 12 & 7, ", dual playfield" if v & 0x400 else "")
    return None


class Map:
    """Parsed annotation file."""

    def __init__(self, path):
        self.entries, self.files, self.equ, self.fields, self.consts = [], [], [], [], []
        self.labels, self.kind, self.block, self.inline, self.before = {}, {}, {}, {}, {}
        self.noref, self.expr, self.words, self.stops = set(), {}, {}, set()
        self.smc, self.smcnote = {}, {}
        self.rept = {}
        self.copgen, self.includes = [], []
        self.output, self.title, self.header = None, "", []
        pending = []
        for n, ln in enumerate(open(path), 1):
            s = ln.rstrip()
            if not s.strip() or s.startswith("//"):
                continue
            if s[0] == "#":
                pending.append(s[2:])
                continue
            body, _, note = s.partition("|")
            f, note = body.split(), note.strip()
            try:
                if f[0] == "output":
                    self.output = f[1]
                    self.header, pending = pending, []
                elif f[0] == "title":
                    self.title = s.split(None, 1)[1]
                elif f[0] == "include":
                    self.includes.append(f[1])
                elif f[0] == "entry":
                    self.entries.extend(int(x, 16) for x in f[1:])
                elif f[0] in ("file", "sub", "endsub"):
                    self.files.append((int(f[1], 16), f[0], f[2] if len(f) > 2 else "", note,
                                       pending if f[0] != "endsub" else []))
                    if f[0] != "endsub":
                        pending = []
                elif f[0] == "equ":
                    lo, hi = (int(f[3], 16), int(f[4], 16)) if len(f) > 3 else (0, 1 << 32)
                    self.equ.append((int(f[2], 16), f[1], lo, hi, note))
                elif f[0] == "const":
                    self.consts.append((f[1], f[2], note, pending))
                    pending = []
                elif f[0] == "fields":
                    d = dict(x.split("=") for x in f[4:])
                    self.fields.append((int(f[1], 16), int(f[2], 16), int(f[3][1]),
                                        {int(k, 16): v for k, v in d.items()}))
                elif f[0] == "smc":
                    self.smc[int(f[1], 16)] = f[2]
                    if note:
                        self.smcnote[int(f[1], 16)] = note
                elif f[0] == "rept":                 # rept ADDR COUNT: unrolled code
                    self.rept[int(f[1], 16)] = int(f[2])
                elif f[0] == "stop":
                    self.stops.update(int(x, 16) for x in f[1:])
                elif f[0] == "noref":
                    self.noref.update(int(x, 16) for x in f[1:])
                elif f[0] == "copgen":
                    self.copgen.append((int(f[1], 16), int(f[2], 16)))
                elif f[0] == "word":
                    self.words[int(f[1], 16)] = s.split(None, 2)[2].split("|")[0].strip()
                elif f[0] == "expr":
                    self.expr[int(f[1], 16)] = f[2]
                elif f[1] == ";":
                    self.inline[int(f[0], 16)] = s.split(";", 1)[1].strip()
                elif f[1] == "#":
                    self.before.setdefault(int(f[0], 16), []).append(s.split("#", 1)[1].strip())
                else:
                    a = int(f[0], 16)
                    if a in self.kind:
                        raise ValueError("address given twice")
                    if f[1] != "-":
                        self.labels[a] = f[1]
                    self.kind[a] = (f[2], f[3:])
                    if note:
                        self.inline[a] = note
                    if pending:
                        self.block[a] = pending
                        pending = []
            except (IndexError, ValueError) as e:
                raise SystemExit("%s:%d: %s: %s" % (path, n, e, s))
        self.equ.sort()


class Disassembler:
    def __init__(self, data, org, amap):
        self.map, self.lo, self.hi = amap, org, org + len(data)
        self.mem = bytearray(org) + data + bytes(16)
        self.code, self.refs = {}, {}
        self.errors, self.notes = [], []
        self.bounds = sorted(set(amap.kind) | {self.hi})
        starts = amap.entries + [a for a, k in amap.kind.items() if k[0] == "code"]
        self.trace(starts)
        for a in sorted(self.code):
            if self.region(a)[0] != "code":
                self.errors.append("code at %x is described as data" % a)
        for a in list(amap.inline) + list(amap.before):
            if a not in self.code and a not in amap.kind and not self.in_data(a):
                self.errors.append("comment at %x is not at the start of an instruction" % a)
        self.name_locals()

    def in_data(self, a):
        return self.lo <= a < self.hi and self.region(a)[0] != "code"

    def trace(self, todo):
        while todo:
            a = todo.pop()
            first = True
            while self.lo <= a < self.hi and a not in self.code:
                if not first and a in self.map.kind and self.map.kind[a][0] != "code":
                    self.errors.append("code runs into data at %x" % a)
                    break
                first = False
                try:
                    i = m68k.decode(self.mem, a)
                except m68k.Illegal as e:
                    self.errors.append("illegal instruction at %x (%s)" % (a, e))
                    break
                self.code[a] = i
                for o in i.ops:
                    t = self.target(i, o)
                    if t is not None:
                        self.refs.setdefault(t, []).append(a)
                    if o[0] == "br" or i.op in ("jsr", "jmp") and o[0] in ("absl", "pcd"):
                        todo.append(o[1])
                if i.ends_flow or a in self.map.stops:
                    break
                a += i.length

    def target(self, i, o):
        """Address in the image referenced by an operand, or None."""
        if o[0] in ("br", "pcd", "pcx", "absl", "absw") or \
                o[0] == "imm" and i.size == "l" and i.op != "moveq" and i.pc not in self.map.noref:
            if self.lo <= o[1] < self.hi:
                return o[1]
        return None

    def region(self, a):
        """(type, args, start, end) of the region containing address a."""
        k = bisect.bisect_right(self.bounds, a) - 1
        if k < 0:
            return "code", [], self.lo, self.bounds[0]
        s = self.bounds[k]
        t, args = self.map.kind.get(s, ("code", []))
        return t, args, s, self.bounds[k + 1]

    def name_locals(self):
        """Name branch targets that only their own routine uses."""
        glob = sorted(a for a, n in self.map.labels.items() if n[0] != ".")
        scope = lambda a: bisect.bisect_right(glob, a)
        count = {}
        taken = {(scope(a), n) for a, n in self.map.labels.items() if n[0] == "."}
        self.local = {}
        self.waits = {}
        for a, i in self.code.items():          # btst #6,DMACONR(a6) / bne *-6
            j = self.code.get(a + i.length)
            if i.op == "btst" and i.ops[1] == ("disp", 6, 2) and i.ops[0][0] == "imm" and \
                    i.ops[0][1] in (6, 14) and j and j.op == "bne" and j.ops[0][1] == a and \
                    j.size == "s" and not self.field(a, 6) and \
                    all(s == a + i.length for s in self.refs.get(a, [])):
                self.waits[a] = i.ops[0][1]
        for t in sorted(self.refs):
            if t in self.map.labels or t in self.map.expr:
                if self.map.labels.get(t, "")[:1] == "." and \
                        any(scope(s) != scope(t) for s in self.refs[t]):
                    self.errors.append("%s at %x is used outside of its routine" % (
                        self.map.labels[t], t))
                continue
            src = self.refs[t]
            if t not in self.code:
                continue                        # resolved as base+offset
            if any(scope(s) != scope(t) for s in src) or scope(t) == 0:
                self.notes.append("automatic name l%04x, used by %s" % (t, " ".join(
                    "%x" % s for s in src)))
                self.local[t] = "l%04x" % t
                continue
            g = scope(t)
            back = all(s >= t for s in src)
            kind = ".wblit" if t in self.waits else ".loop" if back else ".skip"
            while True:
                n = count[g, kind] = count.get((g, kind), 0) + 1
                name = kind if n == 1 else "%s%d" % (kind, n)
                if (g, name) not in taken:
                    break
            self.local[t] = name

    # -- symbols ------------------------------------------------------------------------
    def symbol(self, v, pc, exact=False):
        """Best name for address v as seen from the code at pc."""
        m = self.map
        if v in m.expr:
            return m.expr[v]
        if v in m.smc:
            return m.smc[v]
        if v in m.labels:
            return m.labels[v]
        if v in self.local:
            return self.local[v]
        if self.lo <= v < self.hi:
            for a in range(v, max(v - 10, self.lo), -1):
                if a in self.code and a < v < a + self.code[a].length:
                    n = m.labels.get(a) or self.local.get(a)
                    if n:
                        return "%s+%d" % (n, v - a)
                    self.errors.append("no name for instruction %x modified from %x" % (a, pc))
                    return None
            if exact:
                return None
            s = self.region(v)[2]
            while s not in m.labels and s > self.lo:
                s = self.region(s - 1)[2]
            if s in m.labels:
                if self.region(v)[0] != "code" or self.region(s)[0] == "code":
                    self.notes.append("%x referenced as %s+%d from %x" % (
                        v, m.labels[s], v - s, pc)) if self.region(s)[2] != s else None
                return "%s+%d" % (m.labels[s], v - s)
            return None
        best = None
        for a, n, lo, hi, _ in m.equ:
            if a <= v and lo <= pc < hi and (a == v or not exact):
                if best is None or a > best[0] or a == best[0] and hi - lo < best[2]:
                    best = (a, n, hi - lo)
        if best and v - best[0] < 0x10000:
            return best[1] if v == best[0] else "%s+%d" % (best[1], v - best[0])
        return None

    def operand(self, i, k):
        o, at = i.ops[k], i.extpos[k]
        if at is not None and at in self.map.words and o[0] != "imm":
            w = self.map.words[at]
            return w
        if o[0] == "disp":
            f = self.field(i.pc, o[1])
            if f and o[2] in f:
                return "%s(%s)" % (f[o[2]], m68k.REGS[o[1] + 8])
            if o[1] == 6 and o[2] in REG and f is None:
                return "%s(a6)" % (LONGREG.get(o[2]) if i.size == "l" and o[2] in LONGREG
                                   else REG[o[2]])
        if o[0] == "imm":
            return "#" + self.immediate(i, o[1], at)
        if o[0] == "absl" and 0xDFF000 <= o[1] < 0xDFF200:
            r = o[1] & 0x1FF
            n = LONGREG.get(r) if i.size == "l" and r in LONGREG else REG.get(r & ~1, "$%03x" % r)
            return "CUSTOM+%s" % n + ("+1" if r & 1 else "") if r else "CUSTOM"
        if o[0] == "absl" and o[1] in CIA:
            return CIA[o[1]]
        if o[0] == "absw" and o[1] < 0x100 and not self.equ_exact(o[1], i.pc) and \
                o[1] in VECTORS:
            return "%s.w" % VECTORS[o[1]]

        def sym(v, kind, at_):
            if kind in ("br", "pc", "absl", "absw"):
                n = self.symbol(v, i.pc)
                if n is None and self.lo <= v < self.hi:
                    self.errors.append("no symbol for %x at %x" % (v, i.pc))
                return n
            return None
        return m68k.format_operand(o, i.size, sym, at)

    def field(self, pc, reg):
        for lo, hi, r, d in self.map.fields:
            if lo <= pc < hi and r == reg:
                return d
        return None

    def generates_copper(self, i):
        return any(lo <= i.pc < hi for lo, hi in self.map.copgen) and i.ops[-1][0] in (
            "d", "post", "disp", "ind")

    def immediate(self, i, v, at):
        size, op = i.size, i.op
        if at in self.map.words:
            return self.map.words[at]
        if self.generates_copper(i) and op == "move":
            if size == "l" and REG.get(v >> 16) and v >> 16 >= 0x80 and not v & 0x10000:
                r, low = "%s<<16" % REG[v >> 16], v & 0xFFFF
                return "(%s)+$%04x" % (r, low) if low else r
            if size == "w" and REG.get(v) and v >= 0x80 and i.ops[-1][0] in ("post", "ind",
                                                                                  "disp"):
                return REG[v]
        if size == "l" and op not in ("moveq", "andi", "btst", "bset", "ori", "eori") \
                and i.pc not in self.map.noref:
            n = self.symbol(v, i.pc) if self.lo <= v < self.hi or self.equ_exact(v, i.pc) \
                else None
            if n:
                return n
        bits = {"b": 8, "w": 16, "l": 32}.get(size, 16)
        sv = v - (1 << bits) if v >> bits - 1 else v
        if op == "moveq":
            sv = m68k.s8(v)
        dst = i.ops[-1]
        to_reg = dst[0] == "disp" and dst[1] == 6 and self.field(i.pc, 6) is None or \
            dst[0] == "absl" and dst[1] > 0x80000
        if op in ("and", "or", "eor", "andi", "ori", "eori") or to_reg and op != "btst":
            return "$%x" % v if v > 9 else str(v)
        if op in ("btst", "bset", "bclr", "bchg", "moveq", "addq", "subq") or \
                op[:2] in ("as", "ls", "ro"):
            return str(sv)
        if bits == 8 and v >= 0x80:
            return "$%x" % v
        if -0x100 < sv < 0x100 or -1000 < sv < 1000 and sv % 10 == 0 or \
                -10000 < sv < 10000 and sv % 100 == 0:
            return str(sv)
        return "$%x" % v

    def equ_exact(self, v, pc):
        return any(a == v and lo <= pc < hi for a, _, lo, hi, _ in self.map.equ)

    # -- output ------------------------------------------------------------------------------
    def instruction(self, i):
        name = i.op
        if name in ("movea", "adda", "suba", "cmpa"):
            name = name[:-1]
        bare = i.op in ("moveq", "lea", "pea", "exg", "swap", "link", "trap", "jmp", "jsr") or \
            i.op[:2] == "db" or i.op[0] == "s" and i.op[1:] in m68k.CC
        if i.size and not bare:
            name += "." + i.size
        return name, ",".join(self.operand(i, k) for k in range(len(i.ops)))

    def auto_comment(self, i):
        if i.op != "move" or i.ops[0][0] != "imm":
            return None
        d, v = i.ops[1], i.ops[0][1]
        if self.generates_copper(i) and i.size == "l" and v & 0x1FFFF == 0x1FFFE:
            return "wait line %d" % (v >> 24)
        r = d[2] if d[0] == "disp" and d[1] == 6 and self.field(i.pc, 6) is None else \
            d[1] & 0x1FE if d[0] == "absl" and d[1] >> 12 == 0xDFF else None
        if r is None:
            return None
        return reg_comment(r, v >> 16 if i.size == "l" else v)

    def emit_code(self, a, end):
        while a < end:
            i = self.code.get(a)
            if i is None:
                self.errors.append("unreachable code at %x" % a)
                self.line("", "dc.w", "$%04x" % (self.mem[a] << 8 | self.mem[a + 1]))
                a += 2
                continue
            for c in self.map.before.get(a, ()):
                self.out("; " + c if c else "")
            lab = self.local.get(a)
            if lab and a not in self.map.labels:
                self.out(lab + ":" if lab[0] != "." else lab)
            for t in range(a, a + i.length):
                if t in self.map.smc:
                    self.line(self.map.smc[t], "equ", "*+%d" % (t - a),
                              self.map.smcnote.get(t, "patched by the program"))
            op, args = self.instruction(i)
            n = self.map.rept.get(a)
            if n:                                    # n identical instructions
                if any(self.mem[a + k * i.length:a + (k + 1) * i.length] !=
                       self.mem[a:a + i.length] for k in range(n)):
                    raise SystemExit("rept at %x: the instructions differ" % a)
                self.line("", "rept", str(n), self.map.inline.get(a))
                self.line("", op, args)
                self.line("", "endr")
                a += n * i.length
                continue
            self.line("", op, args, self.map.inline.get(a) or self.auto_comment(i))
            a += i.length
        if a != end:
            self.errors.append("code runs over the end of its region at %x" % end)

    def line(self, label, op, args="", comment=None):
        s = (label + "\t" if label else "\t") + op + ("\t" + args if args else "")
        if comment:
            width = len(s.expandtabs(8))
            s += "\t" * max(1, (48 - width + 7) // 8) + "; " + comment
        self.out(s)

    def out(self, s):
        self.stream[-1].append(s)

    def emit_data(self, kind, args, a, end, first):
        mem = self.mem
        W = lambda p: mem[p] << 8 | mem[p + 1]
        L = lambda p: W(p) << 16 | W(p + 2)
        n = int(args[0]) if args and args[0].isdigit() else 8
        note = self.map.inline.get(a) if not first else None
        if kind in ("w", "sw"):
            if (end - a) & 1:
                raise SystemExit("odd word region at %x" % a)
            for p in range(a, end, 2 * n):
                v = [self.map.words.get(q) or ((str(m68k.s16(W(q))) if kind == "sw" else
                                               "$%04x" % W(q))) for q in range(p, min(p + 2 * n,
                                                                                    end), 2)]
                self.line("", "dc.w", ",".join(v), note if p == a else self.map.inline.get(p))
        elif kind in ("b", "sb"):
            for p in range(a, end, n):
                v = mem[p:min(p + n, end)]
                f = (lambda x: str(m68k.s8(x))) if kind == "sb" else (lambda x: "$%02x" % x)
                self.line("", "dc.b", ",".join(map(f, v)), note if p == a else
                          self.map.inline.get(p))
        elif kind in ("l", "p"):
            for p in range(a, end, 4):
                v = L(p)
                s = self.map.words.get(p)
                if not s and kind == "p":
                    s = self.symbol(v, p) if self.lo <= v < self.hi or \
                        self.equ_exact(v, 0) else None
                self.line("", "dc.l", s or "$%08x" % v, note if p == a else
                          self.map.inline.get(p))
        elif kind == "zero":
            if any(mem[a:end]):
                raise SystemExit("region %x is not zero" % a)
            size = end - a
            if size & 1 or a & 1:
                self.line("", "ds.b", str(size), note)
            elif size == 2:
                self.line("", "dc.w", "0", note)
            elif size == 4:
                self.line("", "dc.l", "0", note)
            else:
                self.line("", "ds.w", str(size // 2), note)
        elif kind == "fill":                         # dcb.size count,value
            unit = {"b": 1, "w": 2, "l": 4}[args[0]]
            v = mem[a:a + unit]
            if mem[a:end] != v * ((end - a) // unit) or (end - a) % unit:
                raise SystemExit("region %x is not a fill" % a)
            self.line("", "dcb.%s" % args[0], "%d,$%x" % ((end - a) // unit,
                                                          int.from_bytes(v, "big")), note)
        elif kind == "txt":
            self.text(a, end)
        elif kind == "cmd":                          # text with commands: c=n bytes
            spec = {}
            for x in args:                           # c=n, or $hh=n for awkward chars
                k, n = x.rsplit("=", 1)
                spec[chr(int(k[1:], 16)) if k.startswith("$") and len(k) > 1 else k] = int(n)
            self.commands(a, end, spec)
        elif kind == "asc":                          # text lines ended by a given byte
            self.ascii(a, end, int(args[0], 16) if args else 0)
        elif kind == "str":                          # fixed width lines
            for p in range(a, end, n):
                self.line("", "dc.b", '"%s"' % mem[p:min(p + n, end)].decode("latin-1"))
        elif kind == "cop":
            self.copper(a, end)
        elif kind == "bin":
            path = args[0]
            self.files[path] = bytes(mem[a:end])
            self.line("", "incbin", '"%s"' % path, note or "%d bytes" % (end - a))
        else:
            raise SystemExit("unknown type " + kind)

    @staticmethod
    def quote(t):
        return "'%s'" % t if '"' in t else '"%s"' % t

    def text(self, a, end):
        """Strings with control codes: leading codes < 32, text, trailing codes."""
        mem, p = self.mem, a
        while p < end:
            parts = []
            while p < end and (mem[p] < 32 or mem[p] > 126) and len(parts) < 16:
                parts.append("$%02x" % mem[p])
                p += 1
            q = p
            while q < end and 32 <= mem[q] < 127 and q - p < 56:
                q += 1
            if q > p:
                parts.append(self.quote(mem[p:q].decode("latin-1")))
            while q < end and (mem[q] > 126 or mem[q] < 32) and len(parts) < 16:
                parts.append("$%02x" % mem[q])
                q += 1
                if mem[q - 1] in (0, 0xFF, 0xFE):
                    break
            self.line("", "dc.b", ",".join(parts))
            p = q

    def commands(self, a, end, spec):
        """Scroll text: plain text in quotes, a command and its parameters on a line
        of their own."""
        mem, p = self.mem, a
        txt = ""

        def flush():
            nonlocal txt
            while txt:
                self.line("", "dc.b", self.quote(txt[:60]))
                txt = txt[60:]
        while p < end:
            c = chr(mem[p])
            if c in spec or not 32 <= mem[p] < 127:
                flush()
                n = spec.get(c, 0)
                body = mem[p:min(p + 1 + n, end)]
                if n <= 1 and all(32 <= x < 127 and x != 34 for x in body):
                    self.line("", "dc.b", self.quote(bytes(body).decode()))
                else:
                    parts = [self.quote(c) if 32 <= mem[p] < 127 else "$%02x" % mem[p]]
                    parts += ["$%02x" % x for x in body[1:]]
                    self.line("", "dc.b", ",".join(parts))
                p += 1 + n
                continue
            txt += c
            p += 1
        flush()

    def ascii(self, a, end, stop):
        mem, p = self.mem, a
        while p < end:
            q = p
            while q < end and mem[q] != stop and q - p < 60:
                q += 1
            parts = []
            k = p
            while k < q:
                j = k
                while j < q and 32 <= mem[j] < 127 and mem[j] not in (34,):
                    j += 1
                if j > k:
                    parts.append(self.quote(mem[k:j].decode("latin-1")))
                    k = j
                else:
                    parts.append("$%02x" % mem[k])
                    k += 1
            if q < end and mem[q] == stop:
                parts.append("$%02x" % stop if stop else "0")
                q += 1
            self.line("", "dc.b", ",".join(parts))
            p = q

    def copper(self, a, end):
        """Copper instructions; the halves of a MOVE may carry their own label."""
        mem = self.mem
        W = lambda p: mem[p] << 8 | mem[p + 1]
        p = a
        if self.cop_half:
            self.line("", "dc.w", self.map.words.get(p, "$%04x" % W(p)), self.map.inline.get(p))
            p += 2
        self.cop_half = False
        while p < end:
            w = W(p)
            c = self.map.inline.get(p) if p != a else self.map.inline.get(p) \
                if p not in self.map.kind else None
            if p + 2 >= end:                        # value word has a label of its own
                self.line("", "dc.w", REG.get(w, "$%04x" % w) if not w & 1 else "$%04x" % w, c)
                self.cop_half = True
                return
            v = W(p + 2)
            if w & 1:
                if w == 0xFFFF and v == 0xFFFE:
                    c = c or "end of list"
                elif v == 0xFFFE:
                    c = c or "wait line %d" % (w >> 8)
                elif v & 1:
                    c = c or "skip if beyond line %d" % (w >> 8)
                self.line("", "dc.w", "$%04x,$%04x" % (w, v), c)
                p += 4
                continue
            name = REG.get(w, "$%03x" % w)
            nxt = W(p + 4) if p + 8 <= end else 0
            if name.endswith("PTH") or name.endswith("LCH"):
                if nxt == w + 2:
                    t = v << 16 | W(p + 6)
                    s = self.symbol(t, p) if self.lo <= t < self.hi or \
                        self.equ_exact(t, 0) else None
                    if s:
                        e = "(%s)" % s if "+" in s else s
                        self.line("", "dc.w", "%s,%s>>16,%s,%s&$ffff" % (
                            name, e, REG[w + 2], e), c)
                        p += 8
                        continue
            vt = self.map.words.get(p + 2, "$%04x" % v)
            self.line("", "dc.w", "%s,%s" % (name, vt), c or reg_comment(w, v))
            p += 4

    def generate(self, outdir):
        self.files = {}
        self.cop_half = False
        stack = []
        marks = sorted(self.map.files, key=lambda f: (f[0], f[1] != "endsub"))
        self.stream = [[]]
        auto = set()
        # automatic labels in data: addresses referenced that are not code
        pts = sorted(set(self.map.kind) | {f[0] for f in marks} | {self.lo})

        def close():
            path = stack.pop()
            self.files[path] = ("\n".join(self.stream.pop()) + "\n").encode("latin-1")

        def open_(path, title, notes):
            self.stream.append([])
            stack.append(path)
            bar = "*" + "-" * 70
            self.out(bar)
            self.out("* %s - %s" % (os.path.basename(path), title))
            for x in notes:
                self.out("* " + x if x else "*")
            self.out(bar)
        for k, a in enumerate(pts):
            end = pts[k + 1] if k + 1 < len(pts) else self.hi
            if a >= self.hi:
                break
            for at, what, path, title, notes in marks:
                if at != a:
                    continue
                if what == "endsub":
                    close()
                elif what == "file":
                    while stack:
                        close()
                    self.stream[0].append('\tinclude\t"%s"' % path +
                                          ("\t; %s" % title if title else ""))
                    open_(path, title, notes)
                else:
                    self.out("")
                    self.line("", "include", '"%s"' % path)
                    open_(path, title, notes)
            kind, args, s, _ = self.region(a)
            first = a in self.map.kind
            if first:
                if a in self.map.block:
                    blk = self.map.block[a]
                    big = blk and blk[0].startswith("=")
                    bar = "*" + ("=" if big else "-") * 76
                    self.out("")
                    self.out(bar)
                    for x in (blk[1:] if big else blk):
                        self.out("* " + x if x else "*")
                    self.out(bar)
                elif kind == "code" and a in self.map.labels and self.map.labels[a][0] != ".":
                    self.out("")
                if a in self.map.labels:
                    n = self.map.labels[a]
                    c = self.map.inline.get(a)
                    s = n + ":" if n[0] != "." else n
                    if c and kind != "code":
                        s += "\t" * max(1, (48 - len(s) + 7) // 8) + "; " + c
                    self.out(s)
            if kind == "code":
                self.cop_half = False
                self.emit_code(a, end)
            else:
                self.emit_data(kind, args, a, end, first)
        while stack:
            close()
        self.main = self.stream[0]
        for path, data in self.files.items():
            p = os.path.join(outdir, path)
            os.makedirs(os.path.dirname(p) or ".", exist_ok=True)
            with open(p, "wb") as f:
                f.write(data)

    def header(self):
        """Equates of the absolute addresses used by this binary."""
        o = []
        seen = set()
        for a, n, lo, hi, note in self.map.equ:
            if n in seen or n in REG.values():
                continue
            seen.add(n)
            s = "%s\tequ\t$%05x" % (n + "\t" * (n_tabs(n) - 1), a)
            if note:
                s += "\t" * max(1, (40 - len(s.expandtabs(8)) + 7) // 8) + "; " + note
            o.append(s)
        for n, v, note, pend in self.map.consts:
            for x in pend:
                o.append("; " + x if x else "")
            s = "%s\tequ\t%s" % (n + "\t" * (n_tabs(n) - 1), v)
            if note:
                s += "\t" * max(1, (40 - len(s.expandtabs(8)) + 7) // 8) + "; " + note
            o.append(s)
        return o


VECTORS = {0x08: "VEC_BUSERR", 0x0C: "VEC_ADDRERR", 0x10: "VEC_ILLEGAL", 0x64: "VEC_LEVEL1",
           0x68: "VEC_LEVEL2", 0x6C: "VEC_LEVEL3", 0x70: "VEC_LEVEL4", 0x74: "VEC_LEVEL5",
           0x78: "VEC_LEVEL6", 0x7C: "VEC_LEVEL7", 0x80: "VEC_TRAP0"}


def main():
    if len(sys.argv) != 5:
        raise SystemExit(__doc__)
    data = open(sys.argv[1], "rb").read()
    org = int(sys.argv[2].replace("$", ""), 16)
    amap = Map(sys.argv[3])
    d = Disassembler(data, org, amap)
    out = sys.argv[4]
    d.generate(out)
    bar = "*" + "-" * 76
    lines = [bar]
    lines += ["* " + os.path.basename(amap.output or "out.s") + " - " + amap.title]
    for x in amap.header:
        lines.append("* " + x if x else "*")
    lines += [bar, ""]
    for inc in amap.includes:
        lines.append('\tinclude\t"%s"' % inc)
    hdr = d.header()
    if hdr:
        lines += [""] + hdr
    lines += ["", "\torg\t$%x" % org, ""]
    lines += d.main
    path = os.path.join(out, amap.output or "out.s")
    os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
    with open(path, "w", encoding="latin-1") as f:
        f.write("\n".join(lines) + "\n")
    for e in sorted(set(d.notes)):
        print("note:", e)
    for e in sorted(set(d.errors)):
        print("ERROR:", e)
    print("%s: %d instructions, %d labels, %d files, %d problems" % (
        amap.output, len(d.code), len(amap.labels) + len(d.local), len(d.files) + 1,
        len(set(d.errors))))
    return 1 if d.errors else 0


if __name__ == "__main__":
    sys.exit(main())
