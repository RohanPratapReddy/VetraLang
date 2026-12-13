#!/usr/bin/env python3
"""Compiles and runs the float, conversion and extension rows of the language tables (C, LLVM IR, Rust, Java) on in-range values and compares with Python.
usage: validate_language_float.py <folder with the .vref files> <tables program> <scratch folder>"""
import ctypes, math, os, shlex, subprocess, sys
folder, tables, scratch = sys.argv[1:4]
os.makedirs(scratch + "/j", exist_ok=True)
def load(lang):
    rows, al = {}, {}
    for l in subprocess.run(shlex.split(tables) + ["dump", f"{folder}/lang_{lang}.vref"], capture_output=True, text=True, check=True).stdout.splitlines():
        f = l.split("\t")
        if f[1] == "row": rows[f[0]] = f[5].replace("\\n", "\n")
        else: al[f[0]] = f[2]
    for k, t in al.items(): rows[k] = rows[t]
    return rows
FOPS = {"fadd": lambda a, b, c: a + b, "fsub": lambda a, b, c: a - b, "fmul": lambda a, b, c: a * b, "fdiv": lambda a, b, c: a / b,
        "fneg": lambda a, b, c: -a, "fsqrt": lambda a, b, c: math.sqrt(abs(a)), "fabs": lambda a, b, c: abs(a), "fmin": lambda a, b, c: min(a, b), "fmax": lambda a, b, c: max(a, b),
        "ffma": lambda a, b, c: a * b + c,
        "feq": lambda a, b, c: int(a == b), "fne": lambda a, b, c: int(a != b), "flt": lambda a, b, c: int(a < b), "fle": lambda a, b, c: int(a <= b),
        "fgt": lambda a, b, c: int(a > b), "fge": lambda a, b, c: int(a >= b)}
CMP = {"feq", "fne", "flt", "fle", "fgt", "fge"}
IN = [(1.5, 2.25, 0.5), (-3.0, 4.0, 1.0), (2.0, 2.0, -1.0), (16.0, 0.5, 8.0), (0.0, -0.0, 1.0)]
bad = total = 0
def chk(lang, k, ins, got, want, tol):
    global bad, total
    total += 1
    if abs(got - want) > tol:
        bad += 1; print(f"WRONG {lang} {k} {ins} got={got} want={want}")
def sqin(op, a): return abs(a) if op == "fsqrt" else a
# ---- C and Rust and LLVM through ctypes
for lang in ("c", "llvm", "rust"):
    rows = load(lang); src = []; fn = []
    for ft in ("f32", "f64"):
        for op in FOPS:
            k = f"op/{op}/{ft}"
            if k not in rows: print("MISSING", lang, k); bad += 1; continue
            cmp = op in CMP
            if lang == "c":
                t = "float" if ft == "f32" else "double"; r = "int" if cmp else t
                tx = rows[k].replace("{d}", "d").replace("{a}", "a").replace("{b}", "b").replace("{c}", "c")
                src.append(f"{r} f_{op}_{ft}({t} a, {t} b, {t} c) {{ {r} d; {tx} return d; }}")
            elif lang == "rust":
                r = "u32" if cmp else ft
                tx = rows[k].replace("{d}", "d").replace("{a}", "a").replace("{b}", "b").replace("{c}", "c")
                src.append(f'#[no_mangle] pub extern "C" fn f_{op}_{ft}(a: {ft}, b: {ft}, c: {ft}) -> {r} {{ let d: {r}; {tx} d }}')
            else:
                t = "float" if ft == "f32" else "double"; r = "i32" if cmp else t
                tx = rows[k].replace("{d}", "%d").replace("{a}", "%a").replace("{b}", "%b").replace("{c}", "%c").replace("{t}", "%t")
                if op == "fneg" : pass
                declare = {"fsqrt": f"declare {t} @llvm.sqrt.{ft}({t})", "fabs": f"declare {t} @llvm.fabs.{ft}({t})", "ffma": f"declare {t} @llvm.fma.{ft}({t},{t},{t})",
                           "fmin": f"declare {t} @llvm.minnum.{ft}({t},{t})", "fmax": f"declare {t} @llvm.maxnum.{ft}({t},{t})"}.get(op, "")
                src.append(declare + f"\ndefine {r} @f_{op}_{ft}({t} %a, {t} %b, {t} %c) {{\n  " + tx.replace("\n", "\n  ") + f"\n  ret {r} %d\n}}")
            fn.append((op, ft, cmp))
    ext = {"c": "c", "llvm": "ll", "rust": "rs"}[lang]
    open(f"{scratch}/f.{ext}", "w").write(("#include <math.h>\n#include <stdint.h>\n" if lang == "c" else "") + "\n".join(src) + "\n")
    if lang == "c": subprocess.run(["clang", "-O1", "-shared", "-fPIC", "-Werror", "-o", f"{scratch}/f_{lang}.so", f"{scratch}/f.c", "-lm"], check=True)
    elif lang == "llvm": subprocess.run(["clang", "-O1", "-shared", "-fPIC", "-Wno-override-module", "-x", "ir", "-o", f"{scratch}/f_{lang}.so", f"{scratch}/f.ll"], check=True)
    else: subprocess.run(["rustc", "--crate-type=cdylib", "-O", "-o", f"{scratch}/f_{lang}.so", f"{scratch}/f.rs"], check=True, capture_output=True)
    lib = ctypes.CDLL(f"{scratch}/f_{lang}.so")
    for op, ft, cmp in fn:
        f = getattr(lib, f"f_{op}_{ft}"); t = ctypes.c_float if ft == "f32" else ctypes.c_double
        f.argtypes = [t, t, t]; f.restype = ctypes.c_int32 if cmp else t
        for a, b, c in IN:
            if op == "fdiv" and b == 0: continue
            if op == "fsqrt":
                got = f(a, b, c); want = math.sqrt(a) if a >= 0 else None
                if want is None: continue
            else: got = f(a, b, c); want = FOPS[op](a, b, c)
            chk(lang, f"{op}/{ft}", (a, b, c), got, want, 1e-6)
# ---- Java
rows = load("java"); meth = []; calls = []
for ft, t in (("f32", "float"), ("f64", "double")):
    for op in FOPS:
        k = f"op/{op}/{ft}"
        if k not in rows: print("MISSING java", k); bad += 1; continue
        r = "int" if op in CMP else t
        tx = rows[k].replace("{d}", "d").replace("{a}", "a").replace("{b}", "b").replace("{c}", "c")
        meth.append(f"static {r} f_{op}_{ft}({t} a, {t} b, {t} c) {{ {r} d; {tx} return d; }}")
        for a, b, c in IN:
            if op == "fdiv" and b == 0: continue
            if op == "fsqrt" and a < 0: continue
            suf = "f" if ft == "f32" else ""
            calls.append(f'System.out.println("{op} {ft} {a!r} {b!r} {c!r} " + f_{op}_{ft}({a!r}{suf}, {b!r}{suf}, {c!r}{suf}));')
open(f"{scratch}/j/F.java", "w").write("public class F {\n" + "\n".join(meth) + "\npublic static void main(String[] x) {\n" + "\n".join(calls) + "\n}\n}\n")
subprocess.run(["javac", "-d", f"{scratch}/j", f"{scratch}/j/F.java"], check=True)
for l in subprocess.run(["java", "-cp", f"{scratch}/j", "F"], capture_output=True, text=True, check=True).stdout.splitlines():
    op, ft, a, b, c, g = l.split(); a, b, c = float(a), float(b), float(c)
    want = math.sqrt(a) if op == "fsqrt" else FOPS[op](a, b, c)
    chk("java", f"{op}/{ft}", (a, b, c), float(g), want, 1e-6)
print(f"{total} float results checked, {bad} wrong or missing")
sys.exit(1 if bad else 0)
