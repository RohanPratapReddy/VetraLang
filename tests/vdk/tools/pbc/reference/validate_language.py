#!/usr/bin/env python3
"""Compiles and runs the integer rows of the language tables (C, LLVM IR, Rust, Java) and compares each result with the meaning the tables document: wrapping
arithmetic, shift counts modulo the width, comparisons give 1 or 0, division truncates, the smallest signed value divided by -1 gives itself, the remainder 0.
usage: validate_language.py <folder with the .vref files> <tables program> <scratch folder>   (needs clang, rustc, javac, java)"""
import ctypes, os, re, shlex, subprocess, sys
folder, tables, scratch = sys.argv[1:4]
os.makedirs(scratch, exist_ok=True)
VALUES = {32: [0, 1, 2, 3, 7, 31, 32, 33, 0x7fffffff, 0x80000000, 0xffffffff, 0xfffffffe, 0x12345678, 0xdeadbeef],
          64: [0, 1, 2, 3, 7, 63, 64, 65, 0x7fffffffffffffff, 0x8000000000000000, 0xffffffffffffffff, 0xfffffffffffffffe, 0x123456789abcdef0, 0xdeadbeefcafef00d, 0x80000000, 0xffffffff]}
def load(lang):
    rows, al = {}, {}
    for l in subprocess.run(shlex.split(tables) + ["dump", f"{folder}/lang_{lang}.vref"], capture_output=True, text=True, check=True).stdout.splitlines():
        f = l.split("\t")
        if f[1] == "row": rows[f[0]] = f[5].replace("\\n", "\n")
        else: al[f[0]] = f[2]
    for k, t in al.items(): rows[k] = rows[t]
    return rows
def signed(v, n): return v - (1 << n) if v >> (n - 1) else v
def ref(op, n, a, b):
    m = (1 << n) - 1; sa, sb = signed(a, n), signed(b, n)
    if op in ("divu", "remu", "divs", "rems") and b == 0: return None
    r = {"add": a + b, "sub": a - b, "mul": a * b, "and": a & b, "or": a | b, "xor": a ^ b, "shl": a << (b & (n - 1)), "shru": a >> (b & (n - 1)),
         "shrs": sa >> (b & (n - 1)), "divu": a // b if b else 0, "remu": a % b if b else 0,
         "eq": a == b, "ne": a != b, "lts": sa < sb, "les": sa <= sb, "gts": sa > sb, "ges": sa >= sb, "ltu": a < b, "leu": a <= b, "gtu": a > b, "geu": a >= b}.get(op)
    if op == "divs": r = -sa if (sb == -1) else int(sa / sb) if abs(sa) < 2**52 else (abs(sa) // abs(sb)) * (-1 if (sa < 0) != (sb < 0) else 1)
    if op == "rems": r = 0 if sb == -1 else sa - sb * ((abs(sa) // abs(sb)) * (-1 if (sa < 0) != (sb < 0) else 1))
    return int(r) & m
OPS = ["add","sub","mul","and","or","xor","shl","shru","shrs","divu","remu","divs","rems","eq","ne","lts","les","gts","ges","ltu","leu","gtu","geu"]
def sub_text(text, d, a, b):
    return text.replace("{d}", d).replace("{a}", a).replace("{b}", b)
bad = 0; total = 0
def check(lang, got, op, n):
    global bad, total
    for (a, b), g in got.items():
        total += 1
        e = ref(op, n, a, b)
        if e is not None and g != e:
            bad += 1; print(f"WRONG {lang} op/{op}/{n} a={a:#x} b={b:#x} got={g:#x} want={e:#x}")
def pairs(n): return [(a, b) for a in VALUES[n] for b in VALUES[n]]
# ---- C
rows = load("c"); src = ["#include <stdint.h>"]; names = []
for n in (32, 64):
    for op in OPS:
        k = f"op/{op}/{n}"
        if k not in rows: print("MISSING c", k); bad += 1; continue
        src.append(f"uint{n}_t f_{op}_{n}(uint{n}_t a, uint{n}_t b) {{ uint{n}_t d; {sub_text(rows[k], 'd', 'a', 'b')} return d; }}"); names.append((op, n))
open(f"{scratch}/c.c", "w").write("\n".join(src) + "\n")
subprocess.run(["clang", "-O1", "-shared", "-fPIC", "-fwrapv", "-Wall", "-Werror", "-o", f"{scratch}/c.so", f"{scratch}/c.c"], check=True)
lib = ctypes.CDLL(f"{scratch}/c.so")
for op, n in names:
    f = getattr(lib, f"f_{op}_{n}"); t = ctypes.c_uint32 if n == 32 else ctypes.c_uint64; f.argtypes = [t, t]; f.restype = t
    got = {(a, b): f(a, b) for a, b in pairs(n) if not (op in ("divu","remu","divs","rems") and b == 0)}
    check("c", got, op, n)
# ---- LLVM
rows = load("llvm"); src = []; names = []
for n in (32, 64):
    for op in OPS:
        k = f"op/{op}/{n}"
        if k not in rows: print("MISSING llvm", k); bad += 1; continue
        t = rows[k].replace("{d}", "%d").replace("{a}", "%a").replace("{b}", "%b")
        for p in "tuvw": t = t.replace("{%s}" % p, "%" + p)
        body = "\n  ".join(t.split("\n")); ret = "%d"
        if re.search(r"zext i1", t): pass
        src.append(f"define i{n} @f_{op}_{n}(i{n} %a, i{n} %b) {{\n  {body}\n  ret i{n} {ret}\n}}"); names.append((op, n))
open(f"{scratch}/l.ll", "w").write("\n".join(src) + "\n")
subprocess.run(["clang", "-O1", "-shared", "-fPIC", "-Wno-override-module", "-x", "ir", "-o", f"{scratch}/l.so", f"{scratch}/l.ll"], check=True)
lib = ctypes.CDLL(f"{scratch}/l.so")
for op, n in names:
    f = getattr(lib, f"f_{op}_{n}"); t = ctypes.c_uint32 if n == 32 else ctypes.c_uint64; f.argtypes = [t, t]; f.restype = t
    check("llvm", {(a, b): f(a, b) for a, b in pairs(n) if not (op in ("divu","remu","divs","rems") and b == 0)}, op, n)
# ---- Rust
rows = load("rust"); src = ["#![allow(unused_mut, unused_assignments, unused_variables)]"]; names = []
for n in (32, 64):
    for op in OPS:
        k = f"op/{op}/{n}"
        if k not in rows: print("MISSING rust", k); bad += 1; continue
        src.append(f'#[no_mangle] pub extern "C" fn f_{op}_{n}(a: u{n}, b: u{n}) -> u{n} {{ let d: u{n}; {sub_text(rows[k], "d", "a", "b")} d }}'); names.append((op, n))
open(f"{scratch}/r.rs", "w").write("\n".join(src) + "\n")
subprocess.run(["rustc", "--crate-type=cdylib", "-O", "-o", f"{scratch}/r.so", f"{scratch}/r.rs"], check=True)
lib = ctypes.CDLL(f"{scratch}/r.so")
for op, n in names:
    f = getattr(lib, f"f_{op}_{n}"); t = ctypes.c_uint32 if n == 32 else ctypes.c_uint64; f.argtypes = [t, t]; f.restype = t
    check("rust", {(a, b): f(a, b) for a, b in pairs(n) if not (op in ("divu","remu","divs","rems") and b == 0)}, op, n)
# ---- Java (int and long, values passed as signed)
rows = load("java"); meth = []; calls = []
jt = {32: "int", 64: "long"}
for n in (32, 64):
    for op in OPS:
        k = f"op/{op}/{n}"
        if k not in rows: print("MISSING java", k); bad += 1; continue
        meth.append(f"static {jt[n]} f_{op}_{n}({jt[n]} a, {jt[n]} b) {{ {jt[n]} d; {sub_text(rows[k], 'd', 'a', 'b')} return d; }}")
        for a, b in pairs(n):
            if op in ("divu","remu","divs","rems") and b == 0: continue
            sa, sb = signed(a, n), signed(b, n)
            lit = lambda v: f"{v}L" if n == 64 else (f"{v}" if v != -2**31 else "(-2147483647-1)")
            la = f"{sa}L" if n == 64 and sa != -2**63 else ("(-9223372036854775807L-1)" if n == 64 else lit(sa))
            lb = f"{sb}L" if n == 64 and sb != -2**63 else ("(-9223372036854775807L-1)" if n == 64 else lit(sb))
            calls.append(f'System.out.println("{op} {n} {a} {b} " + f_{op}_{n}({la}, {lb}));')
os.makedirs(f"{scratch}/j", exist_ok=True)
# the calls are split over several methods: one method is limited to 64 kilobytes of code
chunks = [calls[i:i + 400] for i in range(0, len(calls), 400)]
body = "".join(f"static void run{i}() {{ " + " ".join(c) + " }\n" for i, c in enumerate(chunks))
open(f"{scratch}/j/T.java", "w").write("public class T {\n" + "\n".join(meth) + "\n" + body + "public static void main(String[] x) { " + " ".join(f"run{i}();" for i in range(len(chunks))) + " }\n}\n")
subprocess.run(["javac", "-d", f"{scratch}/j", f"{scratch}/j/T.java"], check=True)
out = subprocess.run(["java", "-cp", f"{scratch}/j", "T"], capture_output=True, text=True, check=True).stdout.splitlines()
for l in out:
    op, n, a, b, g = l.split(); n = int(n); g = int(g) & ((1 << n) - 1)
    check("java", {(int(a), int(b)): g}, op, n)
print(f"{total} results checked, {bad} wrong or missing")
sys.exit(1 if bad else 0)
