#!/usr/bin/env python3
"""A small 68000 assembler that understands the subset of HiSoft Devpac
(GenAm) syntax used by the Mental Hangover sources.

It exists to prove that the sources rebuild the original demo without needing
an Amiga.  Like Devpac with "OPT O-" it never optimises anything: the size of
branches and absolute addresses is exactly the one written in the source.

  * labels in column 1 (or followed by ':'), ".local" labels
  * EQU, =, SET, DC, DCB, DS, EVEN, CNOP, INCLUDE, INCBIN, ORG, SECTION, END
  * IFNE IFEQ IFD IFND ELSEIF/ELSE ENDC, MACRO ENDM \\1..\\9 \\@, REPT ENDR
  * OPT, TTL and friends are accepted and ignored

usage: asm68k.py <source.s> -o <output> [--bin] [-D NAME=VALUE] [--sym FILE]
  default output is an Amiga executable; --bin writes a raw binary (ORG only)
"""
import argparse
import os
import re
import struct
import sys

from m68k import CC

REGNAMES = {"d%d" % i: i for i in range(8)}
REGNAMES.update({"a%d" % i: i + 8 for i in range(8)}, sp=15)
IDENT = r"[A-Za-z_.][A-Za-z0-9_.$]*"
TOKEN = re.compile(r"\s*(\$[0-9a-fA-F]+|%[01]+|\d+|'[^']*'|\"[^\"]*\"|<<|>>|[-+*/()~&|!^]|"
                   + IDENT + ")")
BCC = {"bra": 0, "bsr": 1, "bhs": 4, "blo": 5}
BCC.update({"b" + c: i for i, c in enumerate(CC) if i > 1})
DBCC = {"dbra": 1}
DBCC.update({"db" + c: i for i, c in enumerate(CC)})
SCC = {"s" + c: i for i, c in enumerate(CC)}
SZ = {"b": 0, "w": 1, "l": 2}


class AsmError(Exception):
    pass


class Val(int):
    """An integer that remembers how many relocatable symbols it contains."""

    def __new__(cls, v, rel=0):
        o = int.__new__(cls, v)
        o.rel = rel
        return o


def split_args(s):
    """Split on commas that are outside quotes and parentheses."""
    out, cur, depth, q = [], "", 0, None
    for c in s:
        if q:
            cur += c
            q = None if c == q else q
            continue
        if c in "'\"":
            q = c
        elif c == "(":
            depth += 1
        elif c == ")":
            depth -= 1
        if c == "," and depth == 0:
            out.append(cur.strip())
            cur = ""
        else:
            cur += c
    out.append(cur.strip())
    return out


class Assembler:
    def __init__(self, defines):
        self.sym = dict(defines)            # name -> Val (equates and labels)
        self.defines = set(defines)
        self.macros = {}
        self.incdirs = []
        self.cache = {}
        self.files = []

    # -- source reading ------------------------------------------------------
    def find(self, name, base):
        name = name.strip("'\"<>")
        for d in [os.path.dirname(base)] + self.incdirs + [os.path.dirname(self.files[0]), "."]:
            p = os.path.join(d, name)
            if os.path.exists(p):
                return p
        raise AsmError("cannot open " + name)

    def lines(self, path):
        if path not in self.cache:
            with open(path, encoding="latin-1") as f:
                self.cache[path] = [self.parse_line(x.rstrip("\r\n")) for x in f]
        return self.cache[path]

    @staticmethod
    def parse_line(s):
        """-> (label, operation, operand field)"""
        if not s.strip() or s[0] in "*;":
            return None
        label = ""
        m = re.match(r"((?:" + IDENT + r"|\\[@1-9])+):?:?", s)
        if m:
            label, s = m.group(1), s[m.end():]
        else:
            m = re.match(r"\s+(" + IDENT + r"):", s)
            if m:
                label, s = m.group(1), s[m.end():]
        s = s.lstrip()
        if not s or s[0] == ";":
            return (label, "", "") if label else None
        if s[0] == "=":
            op, rest = "=", s[1:]
        else:
            m = re.match(r"\S+", s)
            op, rest = m.group(0).lower(), s[m.end():]
        rest = rest.lstrip()
        # the operand field stops at the first blank or ';' outside quotes
        out, q = "", None
        for c in rest:
            if q:
                q = None if c == q else q
            elif c in "'\"":
                q = c
            elif c in " \t;":
                break
            out += c
        return label, op, out

    # -- expressions -----------------------------------------------------------
    def full(self, name):
        return self.scope + name if name[0] == "." else name

    def value(self, s, need=False):
        toks, p = [], 0
        while p < len(s):
            m = TOKEN.match(s, p)
            if not m:
                raise AsmError("bad expression: " + s)
            toks.append(m.group(1))
            p = m.end()
        self.undefined = False
        pos = 0

        def atom():
            nonlocal pos
            if pos >= len(toks):
                raise AsmError("bad expression: " + s)
            t = toks[pos]
            pos += 1
            if t == "(":
                v = expr(0)
                if pos >= len(toks) or toks[pos] != ")":
                    raise AsmError("missing ) in " + s)
                pos += 1
                return v
            if t == "-":
                v = atom()
                return Val(-v, -v.rel)
            if t == "+":
                return atom()
            if t == "~":
                return Val(~atom())
            if t[0] == "$":
                return Val(int(t[1:], 16))
            if t[0] == "%":
                return Val(int(t[1:], 2))
            if t[0].isdigit():
                return Val(int(t))
            if t[0] in "'\"":
                return Val(int.from_bytes(t[1:-1].encode("latin-1"), "big"))
            if t == "*":
                return Val(self.start, 1 if self.relative else 0)
            n = self.full(t)
            if n in self.sym:
                return self.sym[n]
            if self.final or need:
                raise AsmError("undefined symbol " + n)
            self.undefined = True
            return Val(0, 1 if self.relative else 0)
        # Devpac: shifts bind tighter than logic, then * and /, then + and -
        prec = {"+": 1, "-": 1, "*": 2, "/": 2, "|": 3, "!": 3, "^": 3, "&": 3, "<<": 4, ">>": 4}

        def expr(lv):
            nonlocal pos
            a = atom()
            while pos < len(toks) and prec.get(toks[pos], 0) > lv:
                o = toks[pos]
                pos += 1
                b = expr(prec[o])
                if o == "+":
                    a = Val(a + b, a.rel + b.rel)
                elif o == "-":
                    a = Val(a - b, a.rel - b.rel)
                elif o == "*":
                    a = Val(int(a) * int(b))
                elif o == "/":
                    a = Val(int(a) // int(b))
                elif o == "&":
                    a = Val(int(a) & int(b))
                elif o == "^":
                    a = Val(int(a) ^ int(b))
                elif o == "<<":
                    a = Val(int(a) << int(b))
                elif o == ">>":
                    a = Val(int(a) >> int(b))
                else:
                    a = Val(int(a) | int(b))
            return a
        v = expr(0)
        if pos != len(toks):
            raise AsmError("bad expression: " + s)
        return v

    # -- output -------------------------------------------------------------------
    def here(self):
        return self.org + len(self.out)

    def word(self, v):
        self.out += struct.pack(">H", v & 0xFFFF)

    def long(self, v):
        if v.__class__ is Val and v.rel and self.relative:
            if v.rel != 1:
                raise AsmError("illegal relocatable expression")
            self.relocs.append(len(self.out))
        self.out += struct.pack(">I", v & 0xFFFFFFFF)

    def check(self, v, size, what="value"):
        bits = {"b": 8, "w": 16, "l": 32}[size]
        if getattr(v, "rel", 0) and size != "l" and self.relative and self.final:
            raise AsmError("relocation must be 32 bits")
        if self.final and not -(1 << bits - 1) <= v < 1 << bits:
            raise AsmError("%s out of range: %d" % (what, v))
        return v & (1 << bits) - 1

    # -- operands --------------------------------------------------------------------
    def operand(self, s):
        """-> (mode, register, [extension...]) with deferred expressions."""
        low = s.lower()
        if low in REGNAMES:
            r = REGNAMES[low]
            return ("d", r) if r < 8 else ("a", r - 8)
        if s[:1] == "#":
            return ("imm", s[1:])
        if low in ("sr", "ccr", "usp"):
            return (low,)
        m = re.match(r"-\((\w+)\)$", low)
        if m and m.group(1) in REGNAMES:
            return ("pre", REGNAMES[m.group(1)] - 8)
        m = re.match(r"\((\w+)\)(\+?)$", low)
        if m and REGNAMES.get(m.group(1), 0) >= 8:
            return ("post" if m.group(2) else "ind", REGNAMES[m.group(1)] - 8)
        if low[-1:] == ")":
            k, depth = len(s) - 1, 0
            while True:                                 # matching parenthesis
                depth += {")": 1, "(": -1}.get(s[k], 0)
                if not depth:
                    break
                k -= 1
            inner, disp = [x.strip() for x in low[k + 1:-1].split(",")], s[:k]
            if inner[0] == "pc" or REGNAMES.get(inner[0], 0) >= 8:
                base = None if inner[0] == "pc" else REGNAMES[inner[0]] - 8
                if len(inner) == 1:
                    return ("pcd", disp) if base is None else ("disp", base, disp)
                x, _, sz = inner[1].partition(".")
                ext = REGNAMES[x] << 12 | (0x800 if sz == "l" else 0)
                return ("pcx", disp, ext) if base is None else ("idx", base, disp or "0", ext)
        if low[-2:] == ".w":
            return ("absw", s[:-2])
        if low[-2:] == ".l":
            return ("absl", s[:-2])
        return ("absl", s)

    MODE = {"d": 0, "a": 1, "ind": 2, "post": 3, "pre": 4, "disp": 5, "idx": 6}
    EXT = {"absw": 0x38, "absl": 0x39, "pcd": 0x3A, "pcx": 0x3B, "imm": 0x3C}

    def ea(self, o):
        """6 bit effective address field."""
        if o[0] in self.MODE:
            return self.MODE[o[0]] << 3 | o[1]
        if o[0] not in self.EXT:
            raise AsmError("illegal operand")
        return self.EXT[o[0]]

    def ext(self, o, size):
        """Emit the extension words of an operand."""
        k = o[0]
        if k == "disp":
            self.word(self.check(self.value(o[2]), "w", "displacement"))
        elif k == "idx":
            v = self.value(o[2])
            if self.final and not -128 <= v < 128:
                raise AsmError("index displacement out of range")
            self.word(o[3] | v & 255)
        elif k == "absw":
            v = self.value(o[1])
            self.word(v)
        elif k == "absl":
            self.long(self.value(o[1]))
        elif k == "pcd":
            self.word(self.check(Val(self.value(o[1]) - self.here()), "w", "pc displacement"))
        elif k == "pcx":
            v = self.value(o[1]) - self.here()
            if self.final and not -128 <= v < 128:
                raise AsmError("pc index displacement out of range")
            self.word(o[2] | v & 255)
        elif k == "imm":
            v = self.value(o[1])
            if size == "l":
                self.long(v)
            else:
                self.word(self.check(v, size, "immediate"))

    def reglist(self, s):
        mask = 0
        for part in s.lower().split("/"):
            a, _, b = part.partition("-")
            for r in range(REGNAMES[a], REGNAMES[b or a] + 1):
                mask |= 1 << r
        return mask

    @staticmethod
    def is_reglist(s):
        return bool(re.match(r"(?:[da][0-7]|sp)(?:[-/](?:[da][0-7]|sp))*$", s.lower()))

    # -- instructions ------------------------------------------------------------------
    def instruction(self, op, size, args):
        if op in BCC:
            target = self.value(args[0])
            d = target - (self.start + 2)
            if size in ("s", "b"):
                if self.final and (not -128 <= d < 128 or d == 0):
                    raise AsmError("short branch out of range (%d)" % d)
                self.word(0x6000 | BCC[op] << 8 | d & 255)
            else:
                self.word(0x6000 | BCC[op] << 8)
                self.word(self.check(Val(d), "w", "branch"))
            return
        if op in DBCC:
            self.word(0x50C8 | DBCC[op] << 8 | REGNAMES[args[0].lower()])
            self.word(self.check(Val(self.value(args[1]) - self.here()), "w", "branch"))
            return
        single = {"nop": 0x4E71, "rts": 0x4E75, "rte": 0x4E73, "rtr": 0x4E77, "reset": 0x4E70,
                  "illegal": 0x4AFC, "trapv": 0x4E76}
        if op in single:
            return self.word(single[op])
        if op == "movem":
            size = size or "w"
            if self.is_reglist(args[0]):
                mask, o, d = self.reglist(args[0]), self.operand(args[1]), 0x4880
                if o[0] == "pre":
                    mask = int("{:016b}".format(mask)[::-1], 2)
            else:
                mask, o, d = self.reglist(args[1]), self.operand(args[0]), 0x4C80
            self.word(d | (0x40 if size == "l" else 0) | self.ea(o))
            self.word(mask)
            return self.ext(o, size)
        o = [self.operand(a) for a in args] if args != [""] else []
        if op == "moveq":
            v = self.value(o[0][1])
            if self.final and not -128 <= v < 256:
                raise AsmError("moveq value out of range")
            return self.word(0x7000 | o[1][1] << 9 | v & 255)
        if op in SCC and len(o) == 1:
            self.word(0x50C0 | SCC[op] << 8 | self.ea(o[0]))
            return self.ext(o[0], "b")
        if op == "trap":
            return self.word(0x4E40 | self.value(o[0][1]))
        if op == "stop":
            self.word(0x4E72)
            return self.ext(o[0], "w")
        if op in ("jmp", "jsr", "pea"):
            self.word({"jmp": 0x4EC0, "jsr": 0x4E80, "pea": 0x4840}[op] | self.ea(o[0]))
            return self.ext(o[0], "l")
        if op == "lea":
            self.word(0x41C0 | o[1][1] << 9 | self.ea(o[0]))
            return self.ext(o[0], "l")
        if op == "swap":
            return self.word(0x4840 | o[0][1])
        if op == "ext":
            return self.word((0x48C0 if size == "l" else 0x4880) | o[0][1])
        if op == "exg":
            a, b = o
            if a[0] == b[0]:
                return self.word((0xC140 if a[0] == "d" else 0xC148) | a[1] << 9 | b[1])
            if a[0] == "a":
                a, b = b, a
            return self.word(0xC188 | a[1] << 9 | b[1])
        if op == "link":
            self.word(0x4E50 | o[0][1])
            return self.ext(o[1], "w")
        if op == "unlk":
            return self.word(0x4E58 | o[0][1])
        if op in ("mulu", "muls", "divu", "divs"):
            base = {"mulu": 0xC0C0, "muls": 0xC1C0, "divu": 0x80C0, "divs": 0x81C0}[op]
            self.word(base | o[1][1] << 9 | self.ea(o[0]))
            return self.ext(o[0], "w")
        if op in ("btst", "bchg", "bclr", "bset"):
            k = ["btst", "bchg", "bclr", "bset"].index(op) << 6
            if o[0][0] == "d":
                self.word(0x0100 | k | o[0][1] << 9 | self.ea(o[1]))
            else:
                self.word(0x0800 | k | self.ea(o[1]))
                self.word(self.value(o[0][1]) & 255)
            return self.ext(o[1], "b")
        size = size or "w"
        s = SZ[size] << 6
        if op in ("move", "movea"):
            a, b = o
            if a[0] == "usp" or b[0] == "usp":
                return self.word(0x4E68 | b[1] if a[0] == "usp" else 0x4E60 | a[1])
            if a[0] == "sr":
                self.word(0x40C0 | self.ea(b))
                return self.ext(b, "w")
            if b[0] in ("sr", "ccr"):
                self.word((0x46C0 if b[0] == "sr" else 0x44C0) | self.ea(a))
                return self.ext(a, "w")
            e = self.ea(b)
            self.word({"b": 0x1000, "w": 0x3000, "l": 0x2000}[size]
                      | (e & 7) << 9 | (e & 0x38) << 3 | self.ea(a))
            self.ext(a, size)
            return self.ext(b, size)
        unary = {"clr": 0x4200, "tst": 0x4A00, "neg": 0x4400, "negx": 0x4000, "not": 0x4600}
        if op in unary:
            self.word(unary[op] | s | self.ea(o[0]))
            return self.ext(o[0], size)
        if op in ("tas", "nbcd"):
            self.word({"tas": 0x4AC0, "nbcd": 0x4800}[op] | self.ea(o[0]))
            return self.ext(o[0], "b")
        imm = {"ori": 0x0000, "andi": 0x0200, "subi": 0x0400, "addi": 0x0600, "eori": 0x0A00,
               "cmpi": 0x0C00}
        alu = {"or": 0x8000, "sub": 0x9000, "cmp": 0xB000, "and": 0xC000, "add": 0xD000}
        if op in ("addq", "subq"):
            v = self.value(o[0][1])
            if self.final and not 1 <= v <= 8:
                raise AsmError("quick value out of range")
            self.word(0x5000 | (v & 7) << 9 | (0x100 if op == "subq" else 0) | s | self.ea(o[1]))
            return self.ext(o[1], size)
        if op in ("adda", "suba", "cmpa") or op in ("add", "sub", "cmp") and o[1][0] == "a":
            self.word(alu[op[:3]] | o[1][1] << 9 | (0x1C0 if size == "l" else 0xC0) | self.ea(o[0]))
            return self.ext(o[0], size)
        if op in alu and o[0][0] == "imm" and o[1][0] != "d":
            op += "i"
        if op == "eor" and o[0][0] == "imm":
            op = "eori"
        if op in imm:
            if o[1][0] in ("sr", "ccr"):
                self.word(imm[op] | (0x7C if o[1][0] == "sr" else 0x3C))
                return self.ext(o[0], "w")
            self.word(imm[op] | s | self.ea(o[1]))
            self.ext(o[0], size)
            return self.ext(o[1], size)
        if op == "eor":
            self.word(0xB100 | o[0][1] << 9 | s | self.ea(o[1]))
            return self.ext(o[1], size)
        if op == "cmpm" or op == "cmp" and o[0][0] == "post" and o[1][0] == "post":
            return self.word(0xB108 | o[1][1] << 9 | s | o[0][1])
        if op in alu:
            if o[1][0] == "d":
                self.word(alu[op] | o[1][1] << 9 | s | self.ea(o[0]))
                return self.ext(o[0], size)
            if o[0][0] != "d":
                raise AsmError("illegal operands")
            self.word(alu[op] | o[0][1] << 9 | 0x100 | s | self.ea(o[1]))
            return self.ext(o[1], size)
        if op in ("addx", "subx", "abcd", "sbcd"):
            b = {"addx": 0xD100, "subx": 0x9100, "abcd": 0xC100, "sbcd": 0x8100}[op]
            return self.word(b | o[1][1] << 9 | (s if op[3] == "x" else 0)
                             | (8 if o[0][0] == "pre" else 0) | o[0][1])
        m = re.match(r"(as|ls|rox|ro)([lr])$", op)
        if m:
            k = ["as", "ls", "rox", "ro"].index(m.group(1))
            d = 0x100 if m.group(2) == "l" else 0
            if len(o) == 1 and o[0][0] != "d":
                self.word(0xE0C0 | k << 9 | d | self.ea(o[0]))
                return self.ext(o[0], "w")
            if o[0][0] == "imm":
                v = self.value(o[0][1])
                if self.final and not 1 <= v <= 8:
                    raise AsmError("shift count out of range")
                return self.word(0xE000 | (v & 7) << 9 | d | s | k << 3 | o[1][1])
            return self.word(0xE020 | o[0][1] << 9 | d | s | k << 3 | o[1][1])
        raise AsmError("unknown instruction " + op)

    # -- directives and passes --------------------------------------------------------------
    def define(self, name, v):
        n = self.full(name)
        if not self.final and n in self.sym and n not in self.setsyms:
            if self.seen.get(n):
                raise AsmError("symbol defined twice: " + n)
        if self.final and n not in self.setsyms and self.sym.get(n) != v:
            raise AsmError("phase error on " + n)
        self.seen[n] = True
        self.sym[n] = v

    def data(self, size, args):
        for a in args:
            if len(a) > 1 and a[0] in "'\"" and a[-1] == a[0] and a[0] not in a[1:-1] and \
                    (size == "b" or len(a) - 2 > {"w": 2, "l": 4}[size]):
                self.out += a[1:-1].encode("latin-1")
            elif size == "b":
                self.out.append(self.check(self.value(a), "b"))
            elif size == "w":
                self.word(self.check(self.value(a), "w"))
            else:
                self.long(self.value(a))

    def run_lines(self, lines, where, margs=None, mid=0):
        i = 0
        while i < len(lines):
            ln = lines[i]
            i += 1
            if ln is None:
                continue
            if self.ended:
                return
            try:
                i = self.statement(ln, lines, i, where, margs, mid)
            except (AsmError, KeyError, IndexError, TypeError) as e:
                if isinstance(e, AsmError) and e.args[0].startswith("\0"):
                    raise
                raise AsmError("\0%s:%d: %s\n\t%s" % (where, i, e, "\t".join(ln)))

    def statement(self, ln, lines, i, where, margs, mid):
        label, op, arg = ln
        if margs is not None:
            sub = lambda m: ("_%03d" % mid if m.group(1) == "@" else
                             (margs + [""] * 10)[int(m.group(1)) - 1])
            label, op, arg = [re.sub(r"\\([@1-9])", sub, x) for x in (label, op, arg)]
        if op[:2] == "if" or op in ("else", "elseif", "endc", "endif"):
            return self.conditional(op, arg, lines, i)
        if op == "rept":                             # rept n ... endr
            n, body, depth = self.value(arg, True), [], 0
            while lines[i] is None or lines[i][1] != "endr" or depth:
                if lines[i] is not None and lines[i][1] in ("rept", "endr"):
                    depth += 1 if lines[i][1] == "rept" else -1
                body.append(lines[i])
                i += 1
            if label:
                self.define(label, Val(self.here(), 1 if self.relative else 0))
            for _ in range(int(n)):
                self.run_lines(body, where + " rept", margs, mid)
            return i + 1
        if op == "macro":
            name, body = (label or arg).lower(), []
            while lines[i] is None or lines[i][1] != "endm":
                body.append(lines[i])
                i += 1
            self.macros[name] = body
            return i + 1
        name, _, size = op.partition(".")
        if name in ("equ", "=", "set"):
            if name == "set":
                self.setsyms.add(self.full(label))
            self.start = self.here()
            v = self.value(arg, True)
            if self.full(label) not in self.defines:
                self.define(label, v)
            return i
        self.start = self.here()
        if label and name != "org" and name != "section":
            if label[0] != ".":
                self.scope = label
            self.define(label, Val(self.start, 1 if self.relative else 0))
        if not op:
            return i
        args = split_args(arg)
        if name in self.macros:
            self.count += 1
            self.run_lines(self.macros[name], where + " macro " + name,
                           args if arg else [], self.count)
        elif name == "dc":
            if size != "b" and self.start & 1:
                raise AsmError("dc at odd address")
            self.data(size or "w", args)
        elif name in ("dcb", "ds"):
            n = self.value(args[0], True)
            unit = {"b": 1, "w": 2, "l": 4}[size or "w"]
            v = self.value(args[1]) if len(args) > 1 else 0
            self.out += (v & (1 << 8 * unit) - 1).to_bytes(unit, "big") * n
        elif name == "even":
            if self.start & 1:
                self.out.append(0)
        elif name == "cnop":
            o, n = self.value(args[0], True), self.value(args[1], True)
            while (self.here() - o) % n:
                self.out.append(0)
        elif name == "org":
            if self.out:
                raise AsmError("only one ORG is supported")
            self.org, self.relative = int(self.value(args[0], True)), False
        elif name == "section":
            self.chip = "_c" in args[1].lower() if len(args) > 1 else False
        elif name == "include":
            p = self.find(arg, where)
            if p not in self.files:
                self.files.append(p)
            self.run_lines(self.lines(p), p)
        elif name == "incbin":
            p = self.find(args[0], where)
            if p not in self.files:
                self.files.append(p)
            if p not in self.blobs:
                self.blobs[p] = open(p, "rb").read()
            self.out += self.blobs[p]
        elif name == "incdir":
            self.incdirs.append(arg.strip("'\"<>"))
        elif name == "end":
            self.ended = True
        elif name == "fail":
            raise AsmError("FAIL directive")
        elif name in ("opt", "ttl", "xdef", "output", "page", "list", "nolist", "spc"):
            pass
        else:
            if self.start & 1:
                raise AsmError("instruction at odd address")
            self.instruction(name, size, args)
        return i

    def conditional(self, op, arg, lines, i):
        if op in ("endc", "endif"):
            return i
        if op in ("else", "elseif"):                        # end of a true branch
            return self.skip(lines, i, False)
        if op == "ifd":
            ok = arg in self.sym
        elif op == "ifnd":
            ok = arg not in self.sym
        else:
            v = self.value(arg, True)
            ok = {"ifne": v != 0, "if": v != 0, "ifeq": v == 0, "ifgt": v > 0, "ifge": v >= 0,
                  "iflt": v < 0, "ifle": v <= 0}[op]
        return i if ok else self.skip(lines, i, True)

    @staticmethod
    def skip(lines, i, stop_at_else):
        depth = 0
        while True:
            ln = lines[i]
            i += 1
            if ln is None:
                continue
            if ln[1][:2] == "if":
                depth += 1
            elif ln[1] in ("endc", "endif"):
                if not depth:
                    return i
                depth -= 1
            elif ln[1] in ("else", "elseif") and not depth and stop_at_else:
                return i

    def assemble(self, path):
        self.files = [path]
        self.blobs = {}
        self.setsyms = set()
        for self.final in (False, True):
            self.out, self.relocs = bytearray(), []
            self.org, self.relative, self.chip = 0, True, False
            self.scope, self.ended, self.count = "", False, 0
            self.start = 0
            self.macros, self.seen, self.incdirs = {}, {}, []
            self.run_lines(self.lines(path), path)
        return bytes(self.out)

    def executable(self):
        """Wrap the code in a single (chip memory) hunk with its relocations."""
        code = bytes(self.out) + bytes(-len(self.out) % 4)
        n = len(code) // 4
        mem = 0x40000000 if self.chip else 0
        o = struct.pack(">IIIII", 0x3F3, 0, 1, 0, 0) + struct.pack(">I", n | mem)
        o += struct.pack(">II", 0x3E9, n) + code
        if self.relocs:
            o += struct.pack(">III", 0x3EC, len(self.relocs), 0)
            o += b"".join(struct.pack(">I", r) for r in self.relocs) + struct.pack(">I", 0)
        return o + struct.pack(">I", 0x3F2)


def main():
    p = argparse.ArgumentParser(usage=__doc__)
    p.add_argument("source")
    p.add_argument("-o", "--output", required=True)
    p.add_argument("--bin", action="store_true")
    p.add_argument("-D", action="append", default=[], metavar="NAME=VALUE")
    p.add_argument("--sym")
    o = p.parse_args()
    defs = {}
    for d in o.D:
        n, _, v = d.partition("=")
        defs[n] = Val(int(v.replace("$", "0x"), 0) if v else 1)
    a = Assembler(defs)
    try:
        code = a.assemble(o.source)
    except AsmError as e:
        raise SystemExit(e.args[0].lstrip("\0"))
    if o.bin and a.relocs:
        raise SystemExit("raw binary output needs an ORG")
    open(o.output, "wb").write(code if o.bin else a.executable())
    if o.sym:
        with open(o.sym, "w") as f:
            for n, v in sorted(a.sym.items(), key=lambda x: x[1]):
                if v.rel or not a.relative:
                    print("%08x %s" % (v & 0xFFFFFFFF, n), file=f)
    print("%s: %d bytes, %d relocations, %d files"
          % (o.output, len(code), len(a.relocs), len(a.files)))


if __name__ == "__main__":
    main()
