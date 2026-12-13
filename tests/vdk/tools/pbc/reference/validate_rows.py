#!/usr/bin/env python3
"""Checks the instruction rows of a conversion table with an independent assembler: every row (and every alias, with the registers of the key it stands for) is
written out with real registers and assembled with clang for the target. A row the assembler refuses is a wrong row. This checks the form of each instruction and
the operands it takes, not what it computes (run_rows_x86_64.py does that for the host).
usage: validate_rows.py <dump.tsv> <target>   (dump.tsv is the output of "tables dump")."""
import re, subprocess, sys, tempfile

def classes(key):
    """the class of each role: i (integer register), f (float register of the type of the key), s (single float register), - (not used)"""
    p = key.split("/")
    name = p[1]
    if key.startswith("op/cvt/"):
        src, dst = p[2].split("_")
        return {"d": "f" if dst[0] == "f" else "i", "a": "f" if src[0] == "f" else "i", "b": "i", "t": "s"}, {"d": dst, "a": src, "t": "f32"}
    if name in ("feq", "fne", "flt", "fle", "fgt", "fge"):
        return {"d": "i", "a": "f", "b": "f", "t": "i"}, {"a": p[2], "b": p[2]}
    if name.startswith("f"):
        return {"d": "f", "a": "f", "b": "f", "c": "f", "t": "f"}, {r: p[2] for r in "dabt"}
    return {"d": "i", "a": "i", "b": "i", "t": "i"}, {}

def view(names, bits):
    return names


def amd_instantiate(key, text, regs, mcpu):
    """AMD: the registers of a row are scalar (op/s/...) or vector; the tuple sizes come from the @regs row of the key; some roles of the wave rows are scalar"""
    scalar_all = key.startswith("op/s/")
    scalar_roles = {"op/xlane/ballot": "d", "op/xlane/readfirst": "d", "op/xlane/readlane": "db"}.get(key, "")
    sizes = {r: 1 for r in "dabct"}
    for part in regs.split():
        r, n = part.split("=")
        sizes[r] = int(n)
    base = {"d": 0, "a": 32, "b": 64, "c": 96, "t": 128}
    def sub(m):
        role, which = m.group(1), m.group(2)
        if role not in base:
            return {"m": "0", "i": "7", "l": "target", "f": "target"}[role]
        sc = scalar_all or role in scalar_roles
        if sc:
            n = {"d": 0, "a": 16, "b": 32, "c": 48, "t": 64}[role]
            letter = "s"
        else:
            n, letter = base[role], "v"
        size = sizes[role]
        if which == "lo": return "%s%d" % (letter, n)
        if which == "hi": return "%s%d" % (letter, n + 1)
        if size == 1: return "%s%d" % (letter, n)
        return "%s[%d:%d]" % (letter, n, n + size - 1)
    return re.sub(r"\{([dabctmilf])(?:\.(\w+))?\}", sub, text)

def make(target):
    if target in ("x86_64", "x86_32"):
        w = 64 if target == "x86_64" else 32
        base = {"d": "a", "a": "b", "b": "c", "t": "d"}
        def reg(role, bits, cls, ftype):
            if cls in ("f", "s"):
                return "%xmm" + str("dabtuc".index(role))
            n = base[role]
            bits = bits or w
            return {64: "%r" + n + "x", 32: "%e" + n + "x", 16: "%" + n + "x", 8: "%" + n + "l"}[bits]
        return dict(triple="x86_64-linux-gnu" if w == 64 else "i386-linux-gnu", flags=[], reg=reg, mem="8(%" + ("rbx" if w == 64 else "ebx") + ")", imm="$7", pre="")
    if target == "arm64":
        def reg(role, bits, cls, ftype):
            n = "dabtuc".index(role)
            if cls in ("f", "s"):
                return ("s" if ftype == "f32" else "d") + str(n)
            return ("w" if bits == 32 else "x") + str(n)
        return dict(triple="aarch64-linux-gnu", flags=[], reg=reg, mem="[x1, #8]", imm="#7", pre="")
    if target == "arm32":
        def reg(role, bits, cls, ftype):
            n = "dabtuc".index(role)
            if cls == "s":
                return "s" + str(n * 2 + 1)
            if cls == "f":
                return ("s" if ftype == "f32" else "d") + str(n)
            return "r" + str(n)
        return dict(triple="armv7-linux-gnueabihf", flags=["-mcpu=cortex-a15"], reg=reg, mem="[r1, #8]", imm="#7", pre="")
    if target in ("riscv64", "riscv32"):
        def reg(role, bits, cls, ftype):
            n = "dabtuc".index(role)
            return ("fa" if cls in ("f", "s") else "a") + str(n)
        return dict(triple=target + "-linux-gnu", flags=["-march=" + target.replace("riscv", "rv") + "gc"], reg=reg, mem="8(a1)", imm="7", pre="")
    if target == "powerpc32":
        def reg(role, bits, cls, ftype):
            n = "dabtuc".index(role)
            return str(n + 1 if cls in ("f", "s") else n + 3)
        return dict(triple="powerpc-linux-gnu", flags=[], reg=reg, mem="8(4)", imm="7", pre="")
    if target == "thumb":
        def reg(role, bits, cls, ftype):
            n = "dabtuc".index(role)
            if cls == "s":
                return "s" + str(n * 2 + 1)
            if cls == "f":
                return ("s" if ftype == "f32" else "d") + str(n)
            return "r" + str(n)
        return dict(triple="thumbv7em-none-eabihf", flags=["-mcpu=cortex-m7"], reg=reg, mem="[r1, #8]", imm="#7", pre=".syntax unified\n.thumb\n")
    if target == "mips32":
        def reg(role, bits, cls, ftype):
            n = "dabtuc".index(role)
            if cls in ("f", "s"):
                return "$f" + str(n * 2)
            return "$" + str(4 + n)
        return dict(triple="mips-linux-gnu", flags=["-mcpu=mips32r2", "-mattr=+fp64"] if False else ["-march=mips32r2"], reg=reg, mem="8($5)", imm="7", pre="")
    if target == "msp430":
        def reg(role, bits, cls, ftype):
            return "r" + str(12 + "dabtuc".index(role))
        return dict(triple="msp430-none-elf", flags=[], reg=reg, mem="8(r5)", imm="#7", pre="")
    if target == "avr":
        def reg(role, bits, cls, ftype):
            base = 16 + 2 * "dabtuc".index(role)
            return "r" + str(base + (1 if bits == "hi" else 0))
        return dict(triple="avr-none-elf", flags=["-mmcu=atmega328p"], reg=reg, mem="Z", imm="7", pre="")
    if target == "m68k":
        def reg(role, bits, cls, ftype):
            return "%d" + str("dabtuc".index(role))
        return dict(triple="m68k-linux-gnu", flags=["-mcpu=68020"], reg=reg, mem="(8,%a1)", imm="#7", pre="")
    if target == "sparc":
        def reg(role, bits, cls, ftype):
            return "%o" + str("dabtuc".index(role) + 2)
        return dict(triple="sparc-linux-gnu", flags=[], reg=reg, mem="[%o1+8]", imm="7", pre="")
    if target == "loongarch64":
        def reg(role, bits, cls, ftype):
            n = "dabtuc".index(role)
            return ("$fa" if cls in ("f", "s") else "$a") + str(n)
        return dict(triple="loongarch64-linux-gnu", flags=[], reg=reg, mem="$a1, 8", imm="7", pre="")
    if target == "xtensa":
        def reg(role, bits, cls, ftype):
            return "a" + str(2 + "dabtuc".index(role))
        return dict(triple="xtensa", flags=[], cc1as=sum([["-target-feature", "+" + f] for f in ("mul32", "div32", "sext", "density", "exception")], []), reg=reg, mem="a3, 8", imm="7", pre="", post=".align 4\n")
    if target == "hexagon":
        def reg(role, bits, cls, ftype):
            n = "dabtuc".index(role)
            if ftype and ftype.startswith("f64"): return "r%d:%d" % (2 * n + 1, 2 * n)
            return "r" + str(n)
        return dict(triple="hexagon", flags=[], reg=reg, mem="r1+#8", imm="7", pre="")
    if target == "wasm32":
        # the registers are locals: i32 0-5, i64 6-11, f32 12-17, f64 18-23 (six roles each); the type of a role comes from the key
        def reg(role, bits, cls, ftype):
            n = "dabtuc".index(role)
            key = CURRENT["key"]
            name, last = key.split("/")[1], key.split("/")[-1]
            t = (ftype or "").lower()
            if t[:1] in ("f", "i", "u") and t[1:].isdigit():
                kind, w = ("f" if t[0] == "f" else "i"), int(t[1:])
            elif last in ("f32", "f64"):
                kind, w = "f", int(last[1:])
            else:
                kind, w = "i", (64 if last == "64" else 32)
            if name in ("eq", "ne", "lts", "les", "gts", "ges", "ltu", "leu", "gtu", "geu", "feq", "fne", "flt", "fle", "fgt", "fge") and role == "d": kind, w = "i", 32
            if name == "narrow": w = 32 if role == "d" else 64
            if name == "widen":
                w = 32 if role == "a" else 64
            if name == "cvt" and not ftype: kind, w = "i", 32
            if kind == "f": return str((12 if w == 32 else 18) + n)
            return str((0 if w == 32 else 6) + n)
        return dict(triple="wasm32", flags=["-mcpu=generic"], reg=reg, mem="2", imm="7", pre="f:\n.functype f () -> ()\n.local i32, i32, i32, i32, i32, i32, i64, i64, i64, i64, i64, i64, f32, f32, f32, f32, f32, f32, f64, f64, f64, f64, f64, f64\n", post="end_function\n", bare=True)
    raise SystemExit("no assembler setup for " + target)

CURRENT = {"key": ""}
def instantiate(cfg, key, text):
    CURRENT["key"] = key
    cls, ftype = classes(key)
    def sub(m):
        role, bits = m.group(1), m.group(2)
        if role in "dabtuc":
            return cfg["reg"](role, (bits if bits in ("lo", "hi") else int(bits)) if bits else None, cls.get(role, "i"), ftype.get(role))
        return {"m": cfg["mem"], "i": cfg["imm"], "l": "target", "f": "target"}[role]
    return re.sub(r"\{([dabtucmilf])(?:\.(\d+|lo|hi))?\}", sub, text)

def main():
    dump, target = sys.argv[1], sys.argv[2]
    amd = target.startswith("amdgcn")
    cfg = None if amd else make(target)
    rows, aliases = {}, {}
    for line in open(dump):
        f = line.rstrip("\n").split("\t")
        if len(f) >= 3 and f[1] == "alias": aliases[f[0]] = f[2]
        elif len(f) >= 6 and f[1] == "row" and f[2] == "1": rows[f[0]] = f[5].replace("\\n", "\n")
    facts = {}
    for line in open(dump):
        f = line.rstrip("\n").split("\t")
        if len(f) >= 6 and f[1] == "row" and f[2] == "4": facts[f[0]] = f[5]
        if len(f) >= 3 and f[1] == "alias": facts.setdefault(f[0], None)
    for k in [k for k, v in facts.items() if v is None]:
        t = aliases[k]
        while t in aliases: t = aliases[t]
        facts[k] = facts.get(t, "")
    work = []
    for key, text in rows.items():
        work.append((key, text))
    for key, to in aliases.items():
        seen = 0
        while to in aliases and seen < 9: to, seen = aliases[to], seen + 1
        if to in rows and "@" not in key: work.append((key, rows[to]))
    bad = 0
    for key, text in work:
        if amd:
            body = amd_instantiate(key, text, facts.get(key + "@regs", ""), target)
        else:
            body = instantiate(cfg, key, text)
        if cfg and cfg.get("bare"):
            src = cfg["pre"] + body + "\n" + cfg["post"]
        else:
            src = (cfg["pre"] if cfg else "") + ".text\n" + body + "\n" + (cfg.get("post", "") if cfg else "") + "target:\n"
        with tempfile.TemporaryDirectory(dir="/root/.tmp") as w:
            open(w + "/r.s", "w").write(src)
            if amd:
                triple, flags = "amdgcn-amd-amdhsa", ["-mcpu=gfx1100" if target == "amdgcn_rdna" or "/wmma/" in key else "-mcpu=gfx90a"]
            else:
                triple, flags = cfg["triple"], cfg["flags"]
            if cfg and cfg.get("cc1as") is not None:
                r = subprocess.run(["clang", "-cc1as", "-triple", triple, *cfg["cc1as"], "-filetype", "obj", w + "/r.s", "-o", w + "/r.o"], capture_output=True, text=True)
            else:
                r = subprocess.run(["clang", "--target=" + triple, *flags, "-c", "-x", "assembler", w + "/r.s", "-o", w + "/r.o"], capture_output=True, text=True)
        if r.returncode != 0:
            bad += 1
            print("REFUSED", key, "\n   ", text.replace("\n", " | "), "\n   ", r.stderr.strip().splitlines()[0] if r.stderr.strip() else "")
    print("%s: %d rows and aliases assembled, %d refused" % (target, len(work), bad))
    sys.exit(1 if bad else 0)

main()
