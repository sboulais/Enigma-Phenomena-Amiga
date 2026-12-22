"""MC68000 instruction decoder shared by the disassembler and the emulator.

decode(mem, pc) returns an Ins.  `mem` is any bytes-like object indexed by
absolute address.  Operands are small tuples:

    ('d', n)              Dn                 ('a', n)              An
    ('ind', n)            (An)               ('post', n)           (An)+
    ('pre', n)            -(An)              ('disp', n, d)        d(An)
    ('idx', n, d, x, s)   d(An,Xx.s)         ('absw', a)           a.w
    ('absl', a)           a.l                ('pcd', a)            a(pc)
    ('pcx', a, x, s)      a(pc,Xx.s)         ('imm', v)            #v
    ('regs', [names])     movem list         ('br', a)             branch target
    ('sr',) ('ccr',) ('usp',)

x is 0-15 (D0-D7, A0-A7) and s is 'w' or 'l'.
"""

CC = ["t", "f", "hi", "ls", "cc", "cs", "ne", "eq",
      "vc", "vs", "pl", "mi", "ge", "lt", "gt", "le"]
REGS = ["d%d" % i for i in range(8)] + ["a%d" % i for i in range(7)] + ["sp"]
SIZES = ["b", "w", "l"]


class Illegal(Exception):
    pass


class Ins:
    __slots__ = ("pc", "op", "size", "ops", "length", "extpos")

    def __init__(self, pc, op, size, ops, length, extpos):
        self.pc, self.op, self.size, self.ops = pc, op, size, ops
        self.length = length
        self.extpos = extpos        # address of the extension words of each operand

    @property
    def ends_flow(self):
        return self.op in ("bra", "jmp", "rts", "rte", "rtr", "illegal")


def s8(v):
    return v - 256 if v & 0x80 else v


def s16(v):
    return v - 65536 if v & 0x8000 else v


class _Reader:
    def __init__(self, mem, pc):
        self.mem, self.p = mem, pc

    def w(self):
        p = self.p
        if p + 1 >= len(self.mem):
            raise Illegal("end of memory")
        self.p += 2
        return self.mem[p] << 8 | self.mem[p + 1]

    def l(self):
        return self.w() << 16 | self.w()


# addressing mode classes, as bit sets over the 12 modes
MODES = ["d", "a", "ind", "post", "pre", "disp", "idx", "absw", "absl", "pcd", "pcx", "imm"]
ALL = set(MODES)
DATA = ALL - {"a"}
ALTER = ALL - {"pcd", "pcx", "imm"}
DALTER = ALTER - {"a"}
MALTER = DALTER - {"d"}
CTRL = {"ind", "disp", "idx", "absw", "absl", "pcd", "pcx"}


def _ea(r, mode, reg, size, allowed):
    """Decode an effective address; returns (operand, address of its extension)."""
    at = r.p
    if mode == 0:
        o = ("d", reg)
    elif mode == 1:
        o = ("a", reg)
    elif mode == 2:
        o = ("ind", reg)
    elif mode == 3:
        o = ("post", reg)
    elif mode == 4:
        o = ("pre", reg)
    elif mode == 5:
        o = ("disp", reg, s16(r.w()))
    elif mode == 6:
        e = r.w()
        if e & 0x0700:
            raise Illegal("68020 index")
        o = ("idx", reg, s8(e & 255), e >> 12, "l" if e & 0x800 else "w")
    elif reg == 0:
        o = ("absw", s16(r.w()) & 0xFFFFFFFF)
    elif reg == 1:
        o = ("absl", r.l())
    elif reg == 2:
        o = ("pcd", at + s16(r.w()))
    elif reg == 3:
        e = r.w()
        if e & 0x0700:
            raise Illegal("68020 index")
        o = ("pcx", at + s8(e & 255), e >> 12, "l" if e & 0x800 else "w")
    elif reg == 4:
        if size == "l":
            o = ("imm", r.l())
        else:
            v = r.w()
            if size == "b":
                if v > 255:
                    raise Illegal("byte immediate")
            o = ("imm", v)
    else:
        raise Illegal("bad ea")
    if o[0] not in allowed or (o[0] == "a" and size == "b"):
        raise Illegal("ea not allowed")
    return o, at


def _regs(mask, reverse):
    if reverse:
        mask = int("{:016b}".format(mask)[::-1], 2)
    return ("regs", [i for i in range(16) if mask >> i & 1])


def decode(mem, pc):
    r = _Reader(mem, pc)
    if pc & 1:
        raise Illegal("odd pc")
    w = r.w()
    op, size, ops, pos = _decode(r, w, pc)
    return Ins(pc, op, size, ops, r.p - pc, pos)


def _decode(r, w, pc):
    top, mode, reg = w >> 12, w >> 3 & 7, w & 7
    rx, opm = w >> 9 & 7, w >> 6 & 7
    N = None

    def ea(size, allowed):
        return _ea(r, mode, reg, size, allowed)

    if top == 0:
        if w & 0x100:
            if mode == 1:                                           # movep
                d, at = ("disp", reg, s16(r.w())), r.p - 2
                sz = "l" if opm & 1 else "w"
                return ("movep", sz, [("d", rx), d], [N, at]) if opm & 2 else \
                       ("movep", sz, [d, ("d", rx)], [at, N])
            o, at = ea("b", DATA if opm == 4 else DALTER)
            return (["btst", "bchg", "bclr", "bset"][opm & 3],
                    "l" if mode == 0 else "b", [("d", rx), o], [N, at])
        if rx == 4:
            v, at0 = r.w(), r.p - 2
            if v > 31:
                raise Illegal("bit number")
            o, at = ea("b", (DATA - {"imm"}) if opm == 0 else DALTER)
            if opm > 3:
                raise Illegal("")
            return (["btst", "bchg", "bclr", "bset"][opm],
                    "l" if mode == 0 else "b", [("imm", v), o], [at0, at])
        name = ["ori", "andi", "subi", "addi", N, "eori", "cmpi", N][rx]
        if name is None or opm > 2:
            raise Illegal("")
        sz = SIZES[opm]
        at0 = r.p
        v = r.l() if sz == "l" else r.w()
        if sz == "b" and v > 255:
            raise Illegal("byte immediate")
        if w & 0x3F == 0x3C:
            if name not in ("ori", "andi", "eori") or sz == "l":
                raise Illegal("")
            return name, sz, [("imm", v), ("ccr",) if sz == "b" else ("sr",)], [at0, N]
        o, at = ea(sz, DALTER)
        return name, sz, [("imm", v), o], [at0, at]

    if top in (1, 2, 3):
        sz = {1: "b", 3: "w", 2: "l"}[top]
        s, at = ea(sz, ALL)
        if opm == 1:
            if sz == "b":
                raise Illegal("")
            return "movea", sz, [s, ("a", rx)], [at, N]
        d, at2 = _ea(r, opm, rx, sz, DALTER)
        return "move", sz, [s, d], [at, at2]

    if top == 4:
        if w & 0x1C0 == 0x1C0:
            o, at = ea("l", CTRL)
            return "lea", "l", [o, ("a", rx)], [at, N]
        if w & 0x1C0 == 0x180:
            o, at = ea("w", DATA)
            return "chk", "w", [o, ("d", rx)], [at, N]
        if w & 0x100:
            raise Illegal("")
        if w & 0xFFC0 in (0x40C0, 0x44C0, 0x46C0):
            if w & 0xFFC0 == 0x40C0:
                o, at = ea("w", DALTER)
                return "move", "w", [("sr",), o], [N, at]
            o, at = ea("w", DATA)
            return "move", "w", [o, ("ccr",) if w & 0x200 == 0 else ("sr",)], [at, N]
        hi = w >> 8 & 15
        if hi in (0, 2, 4, 6) and opm < 3:
            o, at = ea(SIZES[opm], DALTER)
            return {0: "negx", 2: "clr", 4: "neg", 6: "not"}[hi], SIZES[opm], [o], [at]
        if hi == 8:
            if opm == 0:
                o, at = ea("b", DALTER)
                return "nbcd", "b", [o], [at]
            if opm == 1:
                if mode == 0:
                    return "swap", "w", [("d", reg)], [N]
                o, at = ea("l", CTRL)
                return "pea", "l", [o], [at]
            sz = "wl"[opm - 2]
            if mode == 0:
                return "ext", sz, [("d", reg)], [N]
            m, at0 = r.w(), r.p - 2
            o, at = ea(sz, (CTRL - {"pcd", "pcx"}) | {"pre"})
            return "movem", sz, [_regs(m, mode == 4), o], [at0, at]
        if hi == 10:
            if w == 0x4AFC:
                return "illegal", N, [], []
            if opm == 3:
                o, at = ea("b", DALTER)
                return "tas", "b", [o], [at]
            o, at = ea(SIZES[opm], DALTER)
            return "tst", SIZES[opm], [o], [at]
        if hi == 12 and opm >= 2:
            sz = "wl"[opm - 2]
            m, at0 = r.w(), r.p - 2
            o, at = ea(sz, CTRL | {"post"})
            return "movem", sz, [o, _regs(m, False)], [at, at0]
        if hi == 14:
            if opm == 2:
                o, at = ea("l", CTRL)
                return "jsr", N, [o], [at]
            if opm == 3:
                o, at = ea("l", CTRL)
                return "jmp", N, [o], [at]
            if opm == 1:
                if mode in (0, 1):
                    return "trap", N, [("imm", w & 15)], [N]
                if mode == 2:
                    return "link", "w", [("a", reg), ("imm", r.w())], [N, r.p - 2]
                if mode == 3:
                    return "unlk", N, [("a", reg)], [N]
                if mode == 4:
                    return "move", "l", [("a", reg), ("usp",)], [N, N]
                if mode == 5:
                    return "move", "l", [("usp",), ("a", reg)], [N, N]
                if mode == 6 and reg != 4 and reg != 2:
                    return {0: "reset", 1: "nop", 3: "rte", 5: "rts", 6: "trapv",
                            7: "rtr"}[reg], N, [], []
                if w == 0x4E72:
                    return "stop", N, [("imm", r.w())], [r.p - 2]
        raise Illegal("")

    if top == 5:
        if opm & 3 == 3:
            cc = CC[w >> 8 & 15]
            if mode == 1:
                at = r.p
                return ("dbf" if cc == "f" else "db" + cc), "w", \
                       [("d", reg), ("br", at + s16(r.w()))], [N, at]
            o, at = ea("b", DALTER)
            return "s" + cc, "b", [o], [at]
        sz = SIZES[opm & 3]
        o, at = ea(sz, ALTER)
        return ("subq" if w & 0x100 else "addq"), sz, [("imm", rx or 8), o], [N, at]

    if top == 6:
        cc = w >> 8 & 15
        name = "bra" if cc == 0 else "bsr" if cc == 1 else "b" + CC[cc]
        d = w & 255
        if d == 0:
            at = r.p
            return name, "w", [("br", at + s16(r.w()))], [at]
        if d & 1:
            raise Illegal("odd branch")
        return name, "s", [("br", pc + 2 + s8(d))], [N]

    if top == 7:
        if w & 0x100:
            raise Illegal("")
        return "moveq", "l", [("imm", w & 255), ("d", rx)], [N, N]

    if top in (8, 9, 11, 12, 13):
        name = {8: "or", 9: "sub", 11: "cmp", 12: "and", 13: "add"}[top]
        if opm & 3 == 3:
            if top in (8, 12):
                o, at = ea("w", DATA)
                return {8: "div", 12: "mul"}[top] + ("s" if opm & 4 else "u"), "w", \
                       [o, ("d", rx)], [at, N]
            sz = "l" if opm & 4 else "w"
            o, at = ea(sz, ALL)
            return name + "a", sz, [o, ("a", rx)], [at, N]
        sz = SIZES[opm & 3]
        if opm < 4:
            o, at = ea(sz, DATA if top in (8, 12) else ALL)
            return name, sz, [o, ("d", rx)], [at, N]
        if top == 11:
            if mode == 1:
                return "cmpm", sz, [("post", reg), ("post", rx)], [N, N]
            o, at = ea(sz, DALTER)
            return "eor", sz, [("d", rx), o], [N, at]
        if mode < 2:
            k = "pre" if mode else "d"
            if top in (9, 13):
                return name + "x", sz, [(k, reg), (k, rx)], [N, N]
            if sz == "b":
                return {8: "sbcd", 12: "abcd"}[top], "b", [(k, reg), (k, rx)], [N, N]
            if top == 12:
                if opm == 5:
                    return "exg", "l", [("a", rx), ("a", reg)] if mode else \
                           [("d", rx), ("d", reg)], [N, N]
                if opm == 6 and mode == 1:
                    return "exg", "l", [("d", rx), ("a", reg)], [N, N]
            raise Illegal("")
        o, at = ea(sz, MALTER)
        return name, sz, [("d", rx), o], [N, at]

    if top == 14:
        names = ["as", "ls", "rox", "ro"]
        lr = "l" if w & 0x100 else "r"
        if opm & 3 == 3:
            if rx > 3:
                raise Illegal("")
            o, at = ea("w", MALTER)
            return names[rx] + lr, "w", [o], [at]
        cnt = ("d", rx) if w & 0x20 else ("imm", rx or 8)
        return names[mode & 3] + lr, SIZES[opm & 3], [cnt, ("d", reg)], [N, N]

    raise Illegal("line %X" % top)


def reglist(regs):
    """[0,1,2,8] -> 'd0-d2/a0'"""
    out = []
    for base, letter in ((0, "d"), (8, "a")):
        idx = [x - base for x in regs if base <= x < base + 8]
        i = 0
        while i < len(idx):
            j = i
            while j + 1 < len(idx) and idx[j + 1] == idx[j] + 1:
                j += 1
            a, b = "%s%d" % (letter, idx[i]), "%s%d" % (letter, idx[j])
            out.append(a if i == j else a + "-" + b)
            i = j + 1
    return "/".join(out)


def fmt_signed(v):
    if -9 <= v <= 9:
        return str(v)
    return ("-$%x" % -v) if v < 0 else "$%x" % v


def format_operand(o, size=None, sym=None, at=None):
    """Text of an operand.  sym(address, kind, at) may return a symbolic name."""
    k = o[0]
    look = (lambda a, kind: (sym(a, kind, at) if sym else None) or "$%x" % a)
    if k in ("d", "a"):
        return REGS[o[1] + (8 if k == "a" else 0)]
    an = REGS[o[1] + 8] if k in ("ind", "post", "pre", "disp", "idx") else None
    if k == "ind":
        return "(%s)" % an
    if k == "post":
        return "(%s)+" % an
    if k == "pre":
        return "-(%s)" % an
    if k == "disp":
        return "%s(%s)" % ((sym and sym(o[2], "disp", at)) or fmt_signed(o[2]), an)
    if k == "idx":
        return "%s(%s,%s.%s)" % (fmt_signed(o[2]), an, REGS[o[3]], o[4])
    if k == "absw":
        return look(o[1], "absw") + ".w"
    if k == "absl":
        return look(o[1], "absl")
    if k == "pcd":
        return look(o[1], "pc") + "(pc)"
    if k == "pcx":
        return "%s(pc,%s.%s)" % (look(o[1], "pc"), REGS[o[2]], o[3])
    if k == "br":
        return look(o[1], "br")
    if k == "imm":
        v = o[1]
        s = sym(v, "imm" + (size or ""), at) if sym and at is not None else None
        if s:
            return "#" + s
        return "#%d" % v if v < 10 else "#$%x" % v
    if k == "regs":
        return reglist(o[1])
    return k


def format_ins(ins, sym=None):
    name = ins.op
    if name in ("movea", "adda", "suba", "cmpa"):
        name = name[:-1]
    if ins.op == "moveq":
        v = s8(ins.ops[0][1])
        return "moveq\t#%d,%s" % (v, REGS[ins.ops[1][1]])
    bare = ins.op in ("lea", "pea", "exg", "swap", "link") or ins.op[:2] == "db" \
        or ins.op[0] == "s" and ins.op[1:] in CC
    if ins.size and not bare:
        name += "." + ins.size
    ops = [format_operand(o, ins.size, sym, at) for o, at in zip(ins.ops, ins.extpos)]
    return name + ("\t" + ",".join(ops) if ops else "")
