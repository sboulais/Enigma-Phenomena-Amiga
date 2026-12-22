"""MC68000 emulation by dynamic translation of basic blocks to Python source.

Every basic block is decoded with m68k.decode(), turned into the text of a
Python function and compiled with exec().  Registers live in locals for the
duration of a block; condition codes that are provably overwritten before being
read are not computed.  This runs at roughly the speed of a real A500.

Self modifying code: writes that hit translated code invalidate the block.  If
the write only touched an immediate operand, the instruction is re-translated
to fetch this operand from memory every time.
"""
import struct

import m68k

RAM = 0x80000                               # 512 KB of chip memory
BITS = {"b": 8, "w": 16, "l": 32}
MASK = {"b": 0xFF, "w": 0xFFFF, "l": 0xFFFFFFFF}
EA_TIME = {"d": 0, "a": 0, "ind": 4, "post": 4, "pre": 6, "disp": 8, "idx": 10,
           "absw": 8, "absl": 12, "pcd": 8, "pcx": 10, "imm": 4}
X, N, Z, V, C = "fx", "fn", "fz", "fv", "fc"
ALLF = {X, N, Z, V, C}
NZVC = {N, Z, V, C}
COND = {
    "t": ("True", set()), "f": ("False", set()),
    "hi": ("not (fc or fz)", {C, Z}), "ls": ("(fc or fz)", {C, Z}),
    "cc": ("not fc", {C}), "cs": ("fc", {C}),
    "ne": ("not fz", {Z}), "eq": ("fz", {Z}),
    "vc": ("not fv", {V}), "vs": ("fv", {V}),
    "pl": ("not fn", {N}), "mi": ("fn", {N}),
    "ge": ("bool(fn)==bool(fv)", {N, V}), "lt": ("bool(fn)!=bool(fv)", {N, V}),
    "gt": ("(not fz and bool(fn)==bool(fv))", {N, Z, V}),
    "le": ("(fz or bool(fn)!=bool(fv))", {N, Z, V}),
}


def flag_use(i):
    """(flags read, flags written) by an instruction."""
    op = i.op
    if op[0] == "b" and op[1:] in COND:
        return COND[op[1:]][1], set()
    if op[0] == "s" and op[1:] in COND:
        return COND[op[1:]][1], set()
    if op[:2] == "db":
        return COND[op[2:]][1], set()
    if op in ("bra", "bsr", "jmp", "jsr", "lea", "pea", "movem", "movea", "adda", "suba",
              "exg", "nop", "movep", "link", "unlk", "reset"):
        return set(), set()
    if op in ("rts",):
        return ALLF, set()
    if op in ("rte", "rtr", "trap", "stop", "illegal", "chk", "trapv"):
        return ALLF, ALLF
    if any(o[0] in ("sr", "ccr") for o in i.ops):
        return (ALLF, set()) if i.ops[0][0] in ("sr", "ccr") else (ALLF, ALLF)
    if op in ("addq", "subq") and i.ops[1][0] == "a" or ("usp",) in i.ops:
        return set(), set()
    if op in ("btst", "bset", "bclr", "bchg"):
        return set(), {Z}
    if op in ("add", "addi", "addq", "sub", "subi", "subq", "neg"):
        return set(), ALLF
    if op in ("addx", "subx", "negx", "abcd", "sbcd", "nbcd"):
        return {X, Z}, ALLF
    if op in ("asl", "asr", "lsl", "lsr"):
        imm = len(i.ops) == 1 or i.ops[0][0] == "imm"
        return (set() if imm else {X}), (ALLF if imm else NZVC | {X})
    if op in ("roxl", "roxr"):
        return {X}, ALLF
    if op in ("ror", "rol"):
        return set(), NZVC
    return set(), NZVC                      # move, logic, cmp, tst, clr, mul, div...


def cycles(i):
    """Approximate 68000 timing (exact for the common forms)."""
    op, sz = i.op, i.size
    L = sz == "l"

    def ea(o):
        k = o[0]
        if k not in EA_TIME:
            return 0
        return EA_TIME[k] + (4 if L and k not in ("d", "a") else 0)
    if op in ("move", "movea"):
        d = i.ops[1]
        t = 4 + ea(i.ops[0])
        if d[0] in EA_TIME and d[0] not in ("d", "a"):
            t += EA_TIME[d[0]] - (2 if d[0] == "pre" else 0) + (4 if L else 0)
        return t
    if op == "movem":
        regs = next(o for o in i.ops if o[0] == "regs")[1]
        mem = next(o for o in i.ops if o[0] != "regs")
        t = 8 + len(regs) * (8 if L else 4) + (4 if i.ops[1][0] == "regs" else 0)
        return t + max(0, EA_TIME[mem[0]] - 4 - (2 if mem[0] == "pre" else 0))
    if op in ("muls", "mulu"):              # + 2 per bit, added at run time: see mul()
        return 38 + ea(i.ops[0])
    if op == "divs":
        return 142 + ea(i.ops[0])
    if op == "divu":
        return 120 + ea(i.ops[0])
    if op in ("bra", "jmp"):
        return 10
    if op in ("bsr", "jsr"):
        return 18
    if op in ("rts", "rte"):
        return 16
    if op[:2] == "db":
        return 10
    if op[0] == "b" and op[1:] in COND:
        return 9 if sz == "s" else 11
    if op == "lea":
        return max(4, EA_TIME[i.ops[0][0]])
    if op in ("asl", "asr", "lsl", "lsr", "rol", "ror", "roxl", "roxr"):
        if len(i.ops) == 1:
            return 8 + ea(i.ops[0])
        n = i.ops[0][1] if i.ops[0][0] == "imm" else 6
        return (8 if L else 6) + 2 * n
    if op in ("btst", "bset", "bclr", "bchg"):
        t = 4 if i.ops[0][0] == "d" else 8
        d = i.ops[1]
        if d[0] == "d":
            return t + 4
        return t + EA_TIME[d[0]] + (0 if op == "btst" else 4)
    t = 4 + sum(ea(o) for o in i.ops)
    if i.ops and i.ops[-1][0] not in ("d", "a") and op not in ("cmp", "cmpi", "tst", "cmpm"):
        t += 8 if L else 4
    elif L and op not in ("moveq", "tst", "clr", "exg", "swap", "ext"):
        t += 4 if op == "cmp" or op == "cmpa" else 2
    return t


class Translator:
    """Turns the basic block at `pc` into a Python function."""

    MAXLEN = 60

    def __init__(self, cpu):
        self.cpu = cpu

    # -- block discovery ---------------------------------------------------
    def block(self, pc):
        out = []
        while len(out) < self.MAXLEN:
            i = m68k.decode(self.cpu.mem, pc)
            out.append(i)
            pc += i.length
            if i.ops and i.ops[-1][0] == "br" or i.ends_flow or i.op in (
                    "jsr", "trap", "stop") or ("sr",) in i.ops:
                break
        return out

    def live(self, pc, depth=0, seen=None):
        """Flags that may be read before being written from pc on."""
        want, live = set(ALLF), set()
        for _ in range(10):
            try:
                i = m68k.decode(self.cpu.mem, pc)
            except m68k.Illegal:
                return live | want
            rd, wr = flag_use(i)
            live |= rd & want
            want = want - wr
            if not want:
                return live
            if i.ops and i.ops[-1][0] == "br":
                if depth >= 3:
                    return live | want
                live |= self.live(i.ops[-1][1], depth + 1) & want
                if i.op == "bra":
                    return live
                if i.op == "bsr":
                    return live | want
            elif i.ends_flow or i.op in ("jsr", "trap", "stop"):
                return live | want
            pc += i.length
        return live | want

    # -- code generation ---------------------------------------------------
    def emit(self, s):
        self.out.append(s)

    def rd(self, n):
        self.used.add(n)
        return "g%d" % n

    def wr(self, n):
        self.used.add(n)
        self.dirty.add(n)
        return "g%d" % n

    def flag(self, f):
        return f in self.need

    def addr(self, o, size, at):
        """Expression of an effective address, emitting (An)+/-(An) updates."""
        k = o[0]
        step = {"b": 1, "w": 2, "l": 4}[size] if size else 0
        if k == "ind":
            return self.rd(o[1] + 8)
        if k in ("post", "pre"):
            r = self.wr(o[1] + 8)
            if o[1] == 7 and size == "b":
                step = 2
            t = self.tmp()
            if k == "post":
                self.emit("%s=%s" % (t, r))
                self.emit("%s=(%s+%d)&0xffffffff" % (r, r, step))
            else:
                self.emit("%s=%s=(%s-%d)&0xffffffff" % (t, r, r, step))
            return t
        if k == "disp":
            return "%s%+d" % (self.rd(o[1] + 8), o[2])
        if k in ("idx", "pcx"):
            base = self.rd(o[1] + 8) + "%+d" % o[2] if k == "idx" else str(o[1])
            x, s = o[-2], o[-1]
            xr = self.rd(x)
            ix = xr if s == "l" else "((%s&0xffff^0x8000)-0x8000)" % xr
            return "(%s+%s)&0xffffffff" % (base, ix)
        if k in ("absw", "absl", "pcd"):
            return str(o[1])
        raise AssertionError(o)

    def tmp(self):
        self.ntmp += 1
        return "t%d" % self.ntmp

    def load(self, o, size, at, a=None):
        """Expression holding the (unsigned) value of an operand."""
        k = o[0]
        if k == "imm":
            if at is not None and at in self.cpu.dynamic:
                return "%s(%d)" % ("r32" if size == "l" else "r16", at)
            return str(o[1])
        if k in ("d", "a"):
            r = self.rd(o[1] + (8 if k == "a" else 0))
            return r if size == "l" else "(%s&%d)" % (r, MASK[size])
        if a is None:
            a = self.addr(o, size, at)
        return "r%d(%s)" % (BITS[size], a)

    def store(self, o, size, v, a=None, at=None):
        k = o[0]
        if k == "d":
            r = self.wr(o[1])
            if size == "l":
                self.emit("%s=%s" % (r, v))
            else:
                self.emit("%s=%s&%d|%s" % (r, r, 0xFFFFFFFF ^ MASK[size], v))
        elif k == "a":
            self.emit("%s=%s" % (self.wr(o[1] + 8), v))
        else:
            if a is None:
                a = self.addr(o, size, at)
            self.emit("w%d(%s,%s)" % (BITS[size], a, v))

    def nz(self, v, size):
        if self.flag(N):
            self.emit("fn=%s>>%d" % (v, BITS[size] - 1))
        if self.flag(Z):
            self.emit("fz=%s==0" % v)

    def logic_flags(self, v, size):
        self.nz(v, size)
        if self.flag(V):
            self.emit("fv=0")
        if self.flag(C):
            self.emit("fc=0")

    def sext(self, v, size):
        h = 1 << BITS[size] - 1
        return "((%s^%d)-%d)" % (v, h, h)

    def rmw(self, o, size, at):
        """Prepare a read-modify-write operand: (value expr, address or None)."""
        if o[0] in ("d", "a"):
            return self.load(o, size, at), None
        a = self.addr(o, size, at)
        if not a.isalnum():
            t = self.tmp()
            self.emit("%s=%s" % (t, a))
            a = t
        return self.load(o, size, at, a), a

    def arith(self, sub, s, d, size, x=False):
        """Emit t = d +/- s with flags; returns the result name."""
        S, D, t = self.tmp(), self.tmp(), self.tmp()
        m, top = MASK[size], BITS[size] - 1
        self.emit("%s=%s" % (S, s))
        self.emit("%s=%s" % (D, d))
        sign = "-" if sub else "+"
        self.emit("%s=%s%s%s%s" % (t, D, sign, S, sign + "(1 if fx else 0)" if x else ""))
        if self.flag(C) or (self.flag(X)):
            c = "%s<0" % t if sub else "%s>%d" % (t, m)
            both = "fc=" if self.flag(C) else ""
            if self.flag(X):
                both += "fx="
            self.emit(both + "(%s)" % c)
        self.emit("%s&=%d" % (t, m))
        if self.flag(V):
            self.emit("fv=((%s^%s)&(%s^%s))>>%d&1" % (
                (D, S, D, t, top) if sub else (S, t, D, t, top)))
        if self.flag(N):
            self.emit("fn=%s>>%d" % (t, top))
        if self.flag(Z):
            self.emit("fz=%s==0%s" % (t, " and fz" if x else ""))
        return t

    def ins(self, i):
        op, sz, ops = i.op, i.size, i.ops
        at = i.extpos + [None, None]
        f = getattr(self, "op_" + op, None)
        if f:
            return f(i, sz, ops, at)
        if op in ("add", "addi", "addq", "sub", "subi", "subq"):
            sub = op[0] == "s"
            if ops[1][0] == "a":                        # addq/subq to An: no flags
                r = self.wr(ops[1][1] + 8)
                return self.emit("%s=(%s%s%s)&0xffffffff" % (
                    r, r, "-" if sub else "+", ops[0][1]))
            s = self.load(ops[0], sz, at[0])
            if not s.isalnum():
                t = self.tmp()
                self.emit("%s=%s" % (t, s))
                s = t
            d, a = self.rmw(ops[1], sz, at[1])
            return self.store(ops[1], sz, self.arith(sub, s, d, sz), a)
        if op in ("adda", "suba"):
            s = self.load(ops[0], sz, at[0])
            if sz == "w":
                s = self.sext(s, "w")
            r = self.wr(ops[1][1] + 8)
            return self.emit("%s=(%s%s%s)&0xffffffff" % (r, r, "+" if op == "adda" else "-", s))
        if op in ("cmp", "cmpi", "cmpa", "cmpm"):
            s = self.load(ops[0], sz, at[0])
            t = self.tmp()
            if op == "cmpa" and sz == "w":
                s = self.sext(s, "w") + "&0xffffffff"
            self.emit("%s=%s" % (t, s))
            size = "l" if op == "cmpa" else sz
            need, self.need = self.need, self.need - {X}
            self.arith(True, t, self.load(ops[1], size, at[1]), size)
            self.need = need
            return
        if op in ("addx", "subx"):
            s = self.load(ops[0], sz, at[0])
            d, a = self.rmw(ops[1], sz, at[1])
            return self.store(ops[1], sz, self.arith(op == "subx", s, d, sz, True), a)
        if op in ("and", "or", "eor", "andi", "ori", "eori"):
            py = {"a": "&", "o": "|", "e": "^"}[op[0]]
            if ops[1][0] in ("sr", "ccr"):
                self.emit("F[:]=fx,fn,fz,fv,fc")
                self.emit("setsr(getsr()%s%s)" % (py, self.load(ops[0], sz, at[0])))
                if ops[1][0] == "ccr":
                    self.emit("fx,fn,fz,fv,fc=F")
                else:
                    self.srchange = True
                return
            s = self.load(ops[0], sz, at[0])
            t = self.tmp()
            self.emit("%s=%s" % (t, s))
            d, a = self.rmw(ops[1], sz, at[1])
            self.emit("%s=%s%s%s" % (t, d, py, t))
            self.logic_flags(t, sz)
            return self.store(ops[1], sz, t, a)
        if op in ("btst", "bset", "bclr", "bchg"):
            m = 31 if sz == "l" else 7
            b = str(ops[0][1] & m) if ops[0][0] == "imm" else "(%s&%d)" % (self.rd(ops[0][1]), m)
            if op == "btst":
                return self.flag(Z) and self.emit(
                    "fz=not %s>>%s&1" % (self.load(ops[1], sz, at[1]), b))
            t, k = self.tmp(), self.tmp()
            self.emit("%s=1<<%s" % (k, b))
            d, a = self.rmw(ops[1], sz, at[1])
            self.emit("%s=%s" % (t, d))
            if self.flag(Z):
                self.emit("fz=not %s&%s" % (t, k))
            e = {"bset": "%s|%s", "bclr": "%s&~%s", "bchg": "%s^%s"}[op] % (t, k)
            return self.store(ops[1], sz, "(" + e + ")", a)
        if op in ("asl", "asr", "lsl", "lsr", "rol", "ror", "roxl", "roxr"):
            return self.shift(op, sz, ops, at)
        if op[0] == "s" and op[1:] in COND:
            return self.store(ops[0], "b", "(255 if %s else 0)" % COND[op[1:]][0], None, at[0])
        raise NotImplementedError(m68k.format_ins(i))

    def shift(self, op, sz, ops, at):
        if len(ops) == 1:
            n, o, p = "1", ops[0], at[0]
        else:
            n = str(ops[0][1]) if ops[0][0] == "imm" else "(%s&63)" % self.rd(ops[0][1])
            o, p = ops[1], at[1]
        d, a = self.rmw(o, sz, p)
        t, c, bits, m = self.tmp(), self.tmp(), BITS[sz], MASK[sz]
        k = self.tmp()
        self.emit("%s=%s" % (k, n))
        self.emit("%s=%s" % (t, d))
        if op in ("asl", "lsl"):
            self.emit("%s=%s<<%s" % (c, t, k))
            if self.flag(V):
                if op == "asl":
                    s = self.sext(t, sz)
                    self.emit("fv=%s<<%s!=%s" % (s, k, self.sext("(%s&%d)" % (c, m), sz)))
                else:
                    self.emit("fv=0")
            self.emit("%s=%s&%d" % (t, c, m))
            self.emit("%s=%s>>%d&1" % (c, c, bits))
        elif op in ("asr", "lsr"):
            src = self.sext(t, sz) if op == "asr" else t
            self.emit("%s=(%s<<1>>%s)" % (c, src, k))
            self.emit("%s=%s>>1&%d" % (t, c, m))
            self.emit("%s&=1" % c)
            if self.flag(V):
                self.emit("fv=0")
        elif op in ("rol", "ror"):
            self.emit("%s%%=%d" % (k, bits))
            if op == "rol":
                self.emit("%s=(%s<<%s|%s>>(%d-%s))&%d" % (t, t, k, t, bits, k, m))
                self.emit("%s=%s&1" % (c, t))
            else:
                self.emit("%s=(%s>>%s|%s<<(%d-%s))&%d" % (t, t, k, t, bits, k, m))
                self.emit("%s=%s>>%d" % (c, t, bits - 1))
            if self.flag(V):
                self.emit("fv=0")
        else:
            self.emit("%s,%s=rox(%s,%s,%d,bool(fx),%s)" % (t, c, t, k, bits, op == "roxl"))
            if self.flag(V):
                self.emit("fv=0")
        if op[0] in "al":
            self.emit("if %s:" % k)
            self.emit(" fc=%s" % c)
            if self.flag(X):
                self.emit(" fx=%s" % c)
            self.emit("else: fc=0")
        else:
            self.emit("fc=%s" % c)
            if op[:3] == "rox":
                self.emit("fx=%s" % c)
        self.nz(t, sz)
        self.store(o, sz, t, a)

    def op_move(self, i, sz, ops, at):
        s, d = ops
        if s[0] == "usp":
            return self.emit("%s=usp()" % self.wr(d[1] + 8))
        if d[0] == "usp":
            return self.emit("setusp(%s)" % self.rd(s[1] + 8))
        if s[0] == "sr":
            self.emit("F[:]=fx,fn,fz,fv,fc")
            return self.store(d, "w", "getsr()", None, at[1])
        if d[0] in ("sr", "ccr"):
            v = self.load(s, "w", at[0])
            self.emit("setsr(%s)" % (v if d[0] == "sr" else "getsr()&0xff00|(%s&31)" % v))
            if d[0] == "ccr":
                self.emit("fx,fn,fz,fv,fc=F")
            else:
                self.srchange = True
            return
        t = self.tmp()
        self.emit("%s=%s" % (t, self.load(s, sz, at[0])))
        self.logic_flags(t, sz)
        self.store(d, sz, t, None, at[1])

    def op_movea(self, i, sz, ops, at):
        v = self.load(ops[0], sz, at[0])
        if sz == "w":
            v = self.sext(v, "w") + "&0xffffffff"
        self.emit("%s=%s" % (self.wr(ops[1][1] + 8), v))

    def op_moveq(self, i, sz, ops, at):
        v = m68k.s8(ops[0][1]) & 0xFFFFFFFF
        self.emit("%s=%d" % (self.wr(ops[1][1]), v))
        self.logic_flags(str(v), "l")

    def op_lea(self, i, sz, ops, at):
        self.emit("%s=(%s)&0xffffffff" % (self.wr(ops[1][1] + 8), self.addr(ops[0], None, at[0])))

    def op_pea(self, i, sz, ops, at):
        a = self.addr(ops[0], None, at[0])
        self.store(("pre", 7), "l", "((%s)&0xffffffff)" % a)

    def op_movem(self, i, sz, ops, at):
        step = 2 if sz == "w" else 4
        if ops[0][0] == "regs":
            regs, o = ops[0][1], ops[1]
            if o[0] == "pre":
                r = self.wr(o[1] + 8)
                for n in reversed(regs):
                    self.emit("%s=(%s-%d)&0xffffffff" % (r, r, step))
                    v = self.rd(n)
                    self.emit("w%d(%s,%s)" % (step * 8, r, v if step == 4 else v + "&0xffff"))
                return
            a = self.tmp()
            self.emit("%s=%s" % (a, self.addr(o, None, at[1])))
            for k, n in enumerate(regs):
                v = self.rd(n)
                self.emit("w%d(%s+%d,%s)" % (step * 8, a, k * step,
                                             v if step == 4 else v + "&0xffff"))
            return
        o, regs = ops[0], ops[1][1]
        a = self.tmp()
        self.emit("%s=%s" % (a, self.rd(o[1] + 8) if o[0] == "post" else
                             self.addr(o, None, at[0])))
        for k, n in enumerate(regs):
            v = "r%d(%s+%d)" % (step * 8, a, k * step)
            if sz == "w":
                v = self.sext(v, "w") + "&0xffffffff"
            self.emit("%s=%s" % (self.wr(n), v))
        if o[0] == "post":
            self.emit("%s=(%s+%d)&0xffffffff" % (self.wr(o[1] + 8), a, step * len(regs)))

    def op_clr(self, i, sz, ops, at):
        self.store(ops[0], sz, "0", None, at[0])
        self.logic_flags("0", sz)

    def op_tst(self, i, sz, ops, at):
        t = self.tmp()
        self.emit("%s=%s" % (t, self.load(ops[0], sz, at[0])))
        self.logic_flags(t, sz)

    def op_not(self, i, sz, ops, at):
        d, a = self.rmw(ops[0], sz, at[0])
        t = self.tmp()
        self.emit("%s=%s^%d" % (t, d, MASK[sz]))
        self.logic_flags(t, sz)
        self.store(ops[0], sz, t, a)

    def op_neg(self, i, sz, ops, at):
        d, a = self.rmw(ops[0], sz, at[0])
        self.store(ops[0], sz, self.arith(True, d, "0", sz), a)

    def op_ext(self, i, sz, ops, at):
        r = self.rd(ops[0][1])
        t = self.tmp()
        src = "b" if sz == "w" else "w"
        self.emit("%s=%s&%d" % (t, self.sext("(%s&%d)" % (r, MASK[src]), src), MASK[sz]))
        self.logic_flags(t, sz)
        self.store(ops[0], sz, t)

    def op_swap(self, i, sz, ops, at):
        r = self.wr(ops[0][1])
        self.emit("%s=(%s>>16|%s<<16)&0xffffffff" % (r, r, r))
        self.logic_flags(r, "l")

    def op_exg(self, i, sz, ops, at):
        a, b = [self.wr(o[1] + (8 if o[0] == "a" else 0)) for o in ops]
        self.emit("%s,%s=%s,%s" % (a, b, b, a))

    def mul(self, sz, ops, at, signed):
        s, r = self.load(ops[0], "w", at[0]), self.rd(ops[1][1])
        # The time depends on the operand.  This matters: programs that use the
        # raster position as a random number depend on the jitter.
        t = self.tmp()
        self.emit("%s=%s" % (t, s))
        s = t
        self.emit("cyc+=(%s).bit_count()*2" % ("(%s^%s<<1)&0xffff" % (t, t) if signed else t))
        d = "(%s&0xffff)" % r
        if signed:
            s, d = self.sext(s, "w"), self.sext(d, "w")
        self.emit("%s=%s*%s&0xffffffff" % (self.wr(ops[1][1]), s, d))
        self.logic_flags(r, "l")

    def op_muls(self, i, sz, ops, at):
        self.mul(sz, ops, at, True)

    def op_mulu(self, i, sz, ops, at):
        self.mul(sz, ops, at, False)

    def op_divs(self, i, sz, ops, at):
        r = self.wr(ops[1][1])
        self.emit("%s,fv=divs(%s,%s,%d)" % (r, r, self.load(ops[0], "w", at[0]), i.pc))
        self.emit("fn=%s>>15&1;fz=%s&0xffff==0;fc=0" % (r, r))

    def op_divu(self, i, sz, ops, at):
        r = self.wr(ops[1][1])
        self.emit("%s,fv=divu(%s,%s,%d)" % (r, r, self.load(ops[0], "w", at[0]), i.pc))
        self.emit("fn=%s>>15&1;fz=%s&0xffff==0;fc=0" % (r, r))

    def op_nop(self, *a):
        pass

    def translate(self, pc):
        ins = self.block(pc)
        last = ins[-1]
        end = last.pc + last.length
        # liveness of the flags at the end of the block, then backwards
        if last.ops and last.ops[-1][0] == "br" and last.op != "bsr":
            live = set(self.live(last.ops[-1][1]))
            if last.op != "bra":
                live |= self.live(end)
        elif last.ends_flow or last.op in ("bsr", "jsr", "trap", "stop") or ("sr",) in last.ops:
            live = set(ALLF)
        else:
            live = set(self.live(end))
        needs = []
        for i in reversed(ins):
            rd, wr = flag_use(i)
            needs.append(live & wr)
            live = live - wr | rd
        needs.reverse()
        self.out, self.used, self.dirty, self.ntmp = [], set(), set(), 0
        self.srchange = False
        cyc = sum(cycles(i) for i in ins)
        body = ins[:-1] if self.is_branch(last) else ins
        for i, need in zip(body, needs):
            self.need = need
            self.ins(i)
        head = list(self.out)
        self.out = []
        loop = False
        if self.is_branch(last):
            self.need = needs[-1]
            loop = self.branch(last, pc, end)
        else:
            self.ret(str(end))
        tail = self.out
        src = ["def f(cyc,limit):"]
        src += [" g%d=R[%d]" % (n, n) for n in sorted(self.used)]
        src.append(" fx,fn,fz,fv,fc=F")
        ind = " "
        if loop:
            src.append(" while 1:")
            ind = "  "
        src.append(ind + "S[0]=cyc")
        src.append(ind + "cyc+=%d" % cyc)
        src += [ind + s for s in head + tail]
        # write back of registers and flags
        wb = ["R[%d]=g%d" % (n, n) for n in sorted(self.dirty)]
        text = []
        for s in src:
            if s.strip().startswith("@WB"):
                pad = s[:len(s) - len(s.lstrip())]
                text += [pad + w for w in wb]
                if not self.srchange:
                    text.append(pad + "F[:]=fx,fn,fz,fv,fc")
            else:
                text.append(s)
        env = self.cpu.env
        exec(compile("\n".join(text), "<%x>" % pc, "exec"), env)
        return env["f"], ins

    @staticmethod
    def is_branch(i):
        return bool(i.ops and i.ops[-1][0] == "br") or i.op in (
            "jmp", "jsr", "rts", "rte", "trap", "stop", "illegal", "rtr")

    def ret(self, e, ind=""):
        self.emit(ind + "@WB")
        self.emit(ind + "return %s,cyc" % e)

    def branch(self, i, start, end):
        op = i.op
        if op == "bra":
            if i.ops[0][1] == start:
                self.emit("if cyc<limit: continue")
                self.ret(str(start))
                return True
            self.ret(str(i.ops[0][1]))
        elif op == "bsr":
            self.store(("pre", 7), "l", str(end))
            self.ret(str(i.ops[0][1]))
        elif op in ("jsr", "jmp"):
            t = self.tmp()
            self.emit("%s=(%s)&0xffffffff" % (t, self.addr(i.ops[0], None, None)))
            if op == "jsr":
                self.store(("pre", 7), "l", str(end))
            self.ret(t)
        elif op == "rts":
            t = self.tmp()
            self.emit("%s=%s" % (t, self.load(("post", 7), "l", None)))
            self.ret(t)
        elif op == "rte":
            self.emit("@WB")
            self.emit("return rte(),cyc")
        elif op[:2] == "db":
            r = self.wr(i.ops[0][1])
            to = i.ops[1][1]
            cc = COND[op[2:]][0]
            self.emit("if not (%s):" % cc)
            self.emit(" t=(%s-1)&0xffff" % r)
            self.emit(" %s=%s&0xffff0000|t" % (r, r))
            self.emit(" if t!=0xffff:")
            if to == start:
                self.emit("  if cyc<limit: continue")
            self.ret(str(to), "  ")
            self.ret(str(end))
            return to == start
        elif op[0] == "b":
            to = i.ops[0][1]
            self.emit("if %s:" % COND[op[1:]][0])
            if to == start:
                self.emit(" if cyc<limit: continue")
            self.ret(str(to), " ")
            self.ret(str(end))
            return to == start
        else:
            self.emit("raise RuntimeError('%s at %x')" % (op, i.pc))
        return False


class CPU:
    def __init__(self, mem, hw_read, hw_write, log=None):
        """hw_read(addr, size) / hw_write(addr, size, value) handle I/O space."""
        self.mem = mem
        self.R = [0] * 16
        self.F = [0] * 5                    # X N Z V C
        self.S = [0]                        # cycle counter, visible to the hardware
        self.sr = 0x0000                    # system byte only
        self.other_sp = 0
        self.dynamic = set()                # immediates read from memory at run time
        self.owner = {}                     # code byte -> block start
        self.codemap = bytearray(RAM)
        self.cache = {}
        self.insns = {}                     # every instruction ever translated
        self.smc = set()                    # addresses hit by self modification
        self.hw_read, self.hw_write = hw_read, hw_write
        self.tr = Translator(self)
        self._env()

    def _env(self):
        M, cm = self.mem, self.codemap
        hr, hw, hit = self.hw_read, self.hw_write, self.code_written
        u16, u32 = struct.Struct(">H").unpack_from, struct.Struct(">I").unpack_from
        p16, p32 = struct.Struct(">H").pack_into, struct.Struct(">I").pack_into

        def r8(a):
            a &= 0xFFFFFF
            return M[a] if a < RAM else hr(a, 1)

        def r16(a):
            a &= 0xFFFFFF
            if a & 1:
                raise RuntimeError("address error: read %x" % a)
            return u16(M, a)[0] if a < RAM else hr(a, 2)

        def r32(a):
            a &= 0xFFFFFF
            if a & 1:
                raise RuntimeError("address error: read %x" % a)
            return u32(M, a)[0] if a < RAM - 2 else hr(a, 2) << 16 | hr(a + 2, 2)

        def w8(a, v):
            a &= 0xFFFFFF
            if a < RAM:
                M[a] = v & 255
                if cm[a]:
                    hit(a, 1)
            else:
                hw(a, 1, v & 255)

        def w16(a, v):
            a &= 0xFFFFFF
            if a & 1:
                raise RuntimeError("address error: write %x" % a)
            if a < RAM:
                p16(M, a, v)
                if cm[a]:
                    hit(a, 2)
            else:
                hw(a, 2, v)

        def w32(a, v):
            a &= 0xFFFFFF
            if a & 1:
                raise RuntimeError("address error: write %x" % a)
            if a < RAM - 2:
                p32(M, a, v)
                if cm[a] or cm[a + 2]:
                    hit(a, 4)
            else:
                hw(a, 2, v >> 16)
                hw(a + 2, 2, v & 0xFFFF)

        def divs(d, s, pc):
            if s == 0:
                raise RuntimeError("division by zero at %x" % pc)
            a, b = (d ^ 0x80000000) - 0x80000000, (s ^ 0x8000) - 0x8000
            q = abs(a) // abs(b)
            if (a < 0) != (b < 0):
                q = -q
            if not -32768 <= q <= 32767:
                return d, 1
            return ((a - q * b) & 0xFFFF) << 16 | q & 0xFFFF, 0

        def divu(d, s, pc):
            if s == 0:
                raise RuntimeError("division by zero at %x" % pc)
            q, r = divmod(d, s)
            return (d, 1) if q > 0xFFFF else (r << 16 | q, 0)

        def rox(v, n, bits, x, left):
            for _ in range(n):
                if left:
                    v = v << 1 | x
                    x = v >> bits & 1
                    v &= (1 << bits) - 1
                else:
                    c = v & 1
                    v = v >> 1 | x << bits - 1
                    x = c
            return v, x

        self.env = {k: v for k, v in locals().items() if k not in ("self", "hit")}
        self.env.update(R=self.R, F=self.F, S=self.S, rte=self.rte,
                        getsr=self.getsr, setsr=self.setsr,
                        usp=lambda: self.other_sp, setusp=self.setusp)
        self.r16, self.r32, self.w16, self.w32 = r16, r32, w16, w32

    def setusp(self, v):
        self.other_sp = v

    def getsr(self):
        x, n, z, v, c = [1 if f else 0 for f in self.F]
        return self.sr | x << 4 | n << 3 | z << 2 | v << 1 | c

    def setsr(self, v):
        if (v ^ self.sr) & 0x2000:          # user/supervisor switch swaps stacks
            self.R[15], self.other_sp = self.other_sp, self.R[15]
        self.sr = v & 0xA700
        self.F[:] = v >> 4 & 1, v >> 3 & 1, v >> 2 & 1, v >> 1 & 1, v & 1

    def interrupt(self, level, pc):
        """Take an autovector interrupt; returns the new pc or None if masked."""
        if (self.sr >> 8 & 7) >= level:
            return None
        old = self.getsr()
        self.setsr(old & 0x1F | 0x2000 | level << 8)
        self.R[15] -= 6
        self.w32(self.R[15] + 2, pc)
        self.w16(self.R[15], old)
        self.S[0] += 44
        return self.r32(0x60 + 4 * level)

    def rte(self):
        sr, pc = self.r16(self.R[15]), self.r32(self.R[15] + 2)
        self.R[15] += 6
        self.setsr(sr)
        return pc

    def code_written(self, a, n):
        """A write hit translated code: drop the blocks, note dynamic immediates."""
        for b in range(a, a + n):
            for start in self.owner.pop(b, ()):
                blk = self.cache.pop(start, None)
                if not blk:
                    continue
                for i in blk[1]:
                    for p in range(i.pc, i.pc + i.length):
                        self.codemap[p] = 0
                    for o, at in zip(i.ops, i.extpos):
                        if o[0] == "imm" and at is not None and \
                                at <= b < at + (4 if i.size == "l" else 2):
                            self.dynamic.add(at)
            self.smc.add(b & ~1)

    def run(self, pc, cyc, limit):
        """Run until the cycle counter reaches limit; returns (pc, cycles)."""
        cache = self.cache
        while cyc < limit:
            b = cache.get(pc)
            if b is None:
                b = self.compile(pc)
            pc, cyc = b[0](cyc, limit)
        return pc, cyc

    def compile(self, pc):
        fn, ins = self.tr.translate(pc)
        for i in ins:
            self.insns[i.pc] = i
            skip = set()
            for o, at in zip(i.ops, i.extpos):
                if at in self.dynamic:
                    skip.update(range(at, at + (4 if i.size == "l" else 2)))
            for p in range(i.pc, i.pc + i.length):
                if p not in skip:
                    self.codemap[p] = 1
                    self.owner.setdefault(p, set()).add(pc)
        self.cache[pc] = b = (fn, ins)
        return b
