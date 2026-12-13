#!/usr/bin/env python3
"""Runs the integer, comparison and floating point rows of the x86_64 table on this machine and compares each result with the meaning of the operation, for edge
case inputs. usage: run_rows_x86_64.py <dump.tsv> (the output of "tables dump" of x86_64.vref). Needs an x86_64 Linux host and clang."""
import ctypes, math, re, shutil, struct, subprocess, sys, tempfile
M64 = (1 << 64) - 1
INTS = [0, 1, 2, 3, 7, 31, 63, 64, 255, 256, 65535, 0x7fffffff, 0x80000000, 0xffffffff, 0x7fffffffffffffff, 0x8000000000000000, 0xffffffffffffffff, 0xfffffffffffffffe, 12345678901, 0x123456789abcdef0]
FLOATS = [0.0, -0.0, 1.0, -1.0, 0.5, 3.25, -7.75, 1e300, -1e300, 1e-300, float("inf"), float("-inf"), float("nan"), 16777216.0, 2.0 ** 40]

def sgn(v, w): v &= (1 << w) - 1; return v - (1 << w) if v >> (w - 1) else v
def cut(v, w): return v & ((1 << w) - 1)

def int_meaning(op, w, a, b):
    ua, ub, sa, sb = cut(a, w), cut(b, w), sgn(a, w), sgn(b, w)
    r = {"add": ua + ub, "sub": ua - ub, "mul": ua * ub, "and": ua & ub, "or": ua | ub, "xor": ua ^ ub,
         "shl": ua << (ub % w), "shru": ua >> (ub % w), "shrs": sa >> (ub % w), "neg": -ua, "not": ~ua, "mov": ua,
         "eq": ua == ub, "ne": ua != ub, "lts": sa < sb, "les": sa <= sb, "gts": sa > sb, "ges": sa >= sb,
         "ltu": ua < ub, "leu": ua <= ub, "gtu": ua > ub, "geu": ua >= ub}.get(op)
    if op in ("divs", "rems", "divu", "remu"):
        if ub == 0 or (op in ("divs", "rems") and sa == -(1 << (w - 1)) and sb == -1):
            return None
        q = abs(sa) // abs(sb) * (1 if (sa < 0) == (sb < 0) else -1) if op in ("divs", "rems") else ua // ub
        r = (q if op in ("divs", "divu") else (sa - q * sb if op == "rems" else ua - q * ub))
    return None if r is None else cut(int(r), w)

def asm(text, wrapper_pre, wrapper_post, regs):
    def sub(m):
        role, view = m.group(1), m.group(2)
        if role in regs:
            return regs[role][int(view) if view else 64]
        return {"m": "(%rbx)", "i": "$7", "l": "target", "f": "target"}[role]
    return wrapper_pre + re.sub(r"\{([dabtmilf])(?:\.(\d+))?\}", sub, text) + "\n" + wrapper_post

IREGS = {"d": {64: "%rax", 32: "%eax", 16: "%ax", 8: "%al"}, "a": {64: "%rbx", 32: "%ebx", 16: "%bx", 8: "%bl"},
         "b": {64: "%rcx", 32: "%ecx", 16: "%cx", 8: "%cl"}, "t": {64: "%rdx", 32: "%edx", 16: "%dx", 8: "%dl"}}
FREGS = {"d": {64: "%xmm0"}, "a": {64: "%xmm1"}, "b": {64: "%xmm2"}, "t": {64: "%xmm3"}}

def build(src):
    w = tempfile.mkdtemp(dir="/root/.tmp")
    open(w + "/r.s", "w").write(".text\n.globl f\nf:\n" + src + "\n.section .note.GNU-stack,\"\",@progbits\n")
    r = subprocess.run(["clang", "-shared", "-nostdlib", "-o", w + "/r.so", w + "/r.s"], capture_output=True, text=True)
    if r.returncode: raise RuntimeError(r.stderr)
    lib = ctypes.CDLL(w + "/r.so")
    shutil.rmtree(w)
    return lib

def main():
    rows = {}
    for line in open(sys.argv[1]):
        f = line.rstrip("\n").split("\t")
        if len(f) >= 6 and f[1] == "row": rows[f[0]] = f[5].replace("\\n", "\n")
    bad = checked = 0
    for key, text in rows.items():
        p = key.split("/")
        if p[1] in ("mov", "add", "sub", "mul", "and", "or", "xor", "shl", "shru", "shrs", "neg", "not", "divs", "divu", "rems", "remu", "eq", "ne", "lts", "les", "gts", "ges", "ltu", "leu", "gtu", "geu") and p[2] in ("32", "64"):
            w = int(p[2])
            lib = build(asm(text, "push %rbx\nmov %rdi, %rbx\nmov %rsi, %rcx\n", "pop %rbx\nret\ntarget:\nret\n", IREGS))
            lib.f.restype = ctypes.c_uint64; lib.f.argtypes = [ctypes.c_uint64, ctypes.c_uint64]
            for a in INTS:
                for b in INTS:
                    want = int_meaning(p[1], w, a, b)
                    if want is None: continue
                    got = cut(lib.f(a, b), w)
                    checked += 1
                    if got != want:
                        bad += 1
                        if bad < 20: print("WRONG", key, hex(a), hex(b), "got", hex(got), "want", hex(want))
        elif p[1] in ("fadd", "fsub", "fmul", "fdiv", "fsqrt") and p[2] == "f64":
            lib = build(asm(text, "movapd %xmm1, %xmm2\nmovapd %xmm0, %xmm1\n", "ret\n", FREGS))
            lib.f.restype = ctypes.c_double; lib.f.argtypes = [ctypes.c_double, ctypes.c_double]
            for a in FLOATS:
                for b in FLOATS:
                    with_np = {"fadd": lambda: a + b, "fsub": lambda: a - b, "fmul": lambda: a * b, "fdiv": lambda: a / b if b != 0 else None, "fsqrt": lambda: math.sqrt(a) if a >= 0 else None}[p[1]]
                    try: want = with_np()
                    except Exception: continue
                    if want is None: continue
                    got = lib.f(a, b); checked += 1
                    if not (got == want or (math.isnan(got) and math.isnan(want))):
                        bad += 1
                        if bad < 20: print("WRONG", key, a, b, "got", got, "want", want)
        elif p[1] in ("feq", "fne", "flt", "fle", "fgt", "fge") and p[2] == "f64":
            regs = {"d": IREGS["d"], "a": FREGS["a"], "b": FREGS["b"], "t": IREGS["t"]}
            lib = build(asm(text, "movapd %xmm1, %xmm2\nmovapd %xmm0, %xmm1\n", "ret\n", regs))
            lib.f.restype = ctypes.c_uint64; lib.f.argtypes = [ctypes.c_double, ctypes.c_double]
            for a in FLOATS:
                for b in FLOATS:
                    want = {"feq": a == b, "fne": a != b, "flt": a < b, "fle": a <= b, "fgt": a > b, "fge": a >= b}[p[1]]
                    got = lib.f(a, b) & 0xffffffff; checked += 1
                    if got != int(want):
                        bad += 1
                        if bad < 20: print("WRONG", key, a, b, "got", got, "want", int(want))
    print("x86_64 rows run: %d results checked, %d wrong" % (checked, bad))
    sys.exit(1 if bad else 0)
main()
