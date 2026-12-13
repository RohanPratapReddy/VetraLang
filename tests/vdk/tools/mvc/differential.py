#!/usr/bin/env python3
"""Differential tests of mvc against clang. Programs are generated into a scratch folder; nothing in the repository is written.

usage: differential.py MVC SCRATCH [--programs N] [--seed S] [--checks on|off]

Each program holds pairs of functions, one in mvc and the same in C, over integer and floating types; the mvc main calls both with the same
random arguments and prints every pair whose results differ in any bit.
"""
import argparse
import os
import random
import subprocess
import sys

INTS = [("int8", "int8_t", 8, True), ("int16", "int16_t", 16, True), ("int32", "int32_t", 32, True), ("int64", "int64_t", 64, True),
        ("uint8", "uint8_t", 8, False), ("uint16", "uint16_t", 16, False), ("uint32", "uint32_t", 32, False), ("uint64", "uint64_t", 64, False)]
ALIASES = {"int8": "i8", "int16": "i16", "int32": "i32", "int64": "i64", "uint8": "u8", "uint16": "u16", "uint32": "u32", "uint64": "u64",
           "float32": "f32", "float64": "f64"}
FLOATS = [("float32", "float", 32), ("float64", "double", 64), ("float80", "long double", 80)]

PRELUDE_C = r"""
#include <stdint.h>
#include <stdbool.h>
#define FLOORED(N, T, U) \
static inline T fdiv_##N(T a, T b) { if (b == (T)-1) return (T)(0 - (U)a); T q = a / b; if ((a % b != 0) && ((a < 0) != (b < 0))) q--; return q; } \
static inline T fmod_##N(T a, T b) { if (b == (T)-1) return 0; T r = a % b; if (r != 0 && ((r < 0) != (b < 0))) r += b; return r; }
FLOORED(int8, int8_t, uint8_t) FLOORED(int16, int16_t, uint16_t) FLOORED(int32, int32_t, uint32_t) FLOORED(int64, int64_t, uint64_t)
"""


class Gen:
    def __init__(self, rng):
        self.r = rng

    def name(self, t):
        if t in ALIASES and self.r.random() < 0.2:
            return ALIASES[t]
        return t

    def constant(self, info):
        v, c, bits, signed = info
        pick = self.r.choice([0, 1, 2, 3, 7, 100, (1 << (bits - 1)) - 1, (1 << bits) - 1, self.r.getrandbits(bits)])
        pick &= (1 << bits) - 1
        if signed and pick >= 1 << (bits - 1):
            pick -= 1 << bits
        if pick == -(1 << 63):
            return "(-9223372036854775807 - 1)", "(-9223372036854775807LL - 1)"
        if pick < 0:
            return "(%d as %s)" % (pick, v), "((%s)(%dLL))" % (c, pick)
        suffix = "ULL" if not signed else "LL"
        return "(%d as %s)" % (pick, v), "((%s)%d%s)" % (c, pick, suffix)

    def integer(self, info, scope, depth, safe_only=False):
        """an expression of the type info: (mvc text, C text)"""
        v, c, bits, signed = info
        r = self.r
        u = "uint%d_t" % bits
        if depth <= 0 or r.random() < 0.18:
            names = [n for n, t in scope if t == v]
            if names and r.random() < 0.8:
                n = r.choice(names)
                return n, n
            return self.constant(info)
        k = r.randrange(13)
        a = lambda: self.integer(info, scope, depth - 1)
        if k in (0, 1, 2):
            op = r.choice(["+", "-", "*"])
            x, y = a(), a()
            # wrapping arithmetic is computed in 64 bit unsigned in C and cut
            return "(%s %s%% %s)" % (x[0], op, y[0]), "((%s)(%s)((uint64_t)%s %s (uint64_t)%s))" % (c, u, x[1], op, y[1])
        if k == 3:
            op = r.choice(["&", "|", "^"])
            x, y = a(), a()
            return "(%s %s %s)" % (x[0], op, y[0]), "((%s)(%s %s %s))" % (c, x[1], op, y[1])
        if k == 4:
            x = a()
            if r.random() < 0.5:
                return "(~%s)" % x[0], "((%s)(~%s))" % (c, x[1])
            if signed:
                return "(0 -%% %s)" % x[0], "((%s)(%s)(0 - (uint64_t)%s))" % (c, u, x[1])
            return "(%s ^ %s)" % (x[0], x[0]), "((%s)0)" % c
        if k == 5:
            x, y = a(), a()
            op = r.choice(["<&s", ">&s"])
            amount = "(%s & %d)" % (y[0], bits - 1)
            camount = "(%s & %d)" % (y[1], bits - 1)
            if op == "<&s":
                return "(%s <&s %s)" % (x[0], amount), "((%s)(%s)((uint64_t)%s << %s))" % (c, u, x[1], camount)
            return "(%s >&s %s)" % (x[0], amount), "((%s)(%s >> %s))" % (c, x[1], camount)
        if k == 6:
            x, y = a(), a()
            op = r.choice(["//", "%"])
            if signed:
                # a divisor that is never zero; the most negative number divided by -1 would trap, so the dividend is moved off it
                d = "((%s & 15) - 8) | 1" % y[0]
                cd = "((%s)(((%s & 15) - 8) | 1))" % (c, y[1])
                xm = "(%s | 1)" % x[0]
                xc = "((%s)(%s | 1))" % (c, x[1])
                f = "fdiv" if op == "//" else "fmod"
                return "(%s %s (%s))" % (xm, op, d), "(%s_%s(%s, %s))" % (f, v, xc, cd)
            cop = "/" if op == "//" else "%"
            return "(%s %s (%s | 1))" % (x[0], op, y[0]), "((%s)(%s %s (%s)(%s | 1)))" % (c, x[1], cop, c, y[1])
        if k == 7:
            op = r.choice(["+", "-", "*"])
            x, y = a(), a()
            # checked arithmetic on operands small enough never to leave the type
            m = {8: 7, 16: 127, 32: 4095, 64: 1048575}[bits]
            if op == "*" and bits == 8:
                m = 7
            if op == "-" and not signed:
                return "(((%s & %d) | %d) - (%s & %d))" % (x[0], m, m + 1, y[0], m), "((%s)(((%s & %d) | %d) - (%s & %d)))" % (c, x[1], m, m + 1, y[1], m)
            return "((%s & %d) %s (%s & %d))" % (x[0], m, op, y[0], m), "((%s)((%s & %d) %s (%s & %d)))" % (c, x[1], m, op, y[1], m)
        if k in (8, 9):
            other = r.choice(INTS)
            x = self.integer(other, scope, depth - 1)
            return "(%s as %s)" % (x[0], self.name(v)), "((%s)%s)" % (c, x[1])
        if k == 10:
            b = self.boolean(scope, depth - 1)
            return "((%s) as %s)" % (b[0], v), "((%s)(%s))" % (c, b[1])
        if k == 11 and not safe_only:
            names = [(n, t) for n, t in scope if t.startswith("arr:" + v)]
            if names:
                n = r.choice(names)[0]
                i = self.integer(INTS[7], scope, depth - 1, True)
                return "%s[(%s & 7) as int64]" % (n, i[0]), "%s[%s & 7]" % (n, i[1])
            return a()
        x = a()
        return x

    def boolean(self, scope, depth):
        r = self.r
        k = r.randrange(5)
        if depth <= 0:
            k = 0
        if k in (0, 1, 2):
            info = r.choice(INTS)
            op = r.choice(["==", "!=", "<", "<=", ">", ">="])
            x, y = self.integer(info, scope, depth - 1), self.integer(info, scope, depth - 1)
            return "(%s %s %s)" % (x[0], op, y[0]), "(%s %s %s)" % (x[1], op, y[1])
        if k == 3:
            op = r.choice(["&&", "||"])
            x, y = self.boolean(scope, depth - 1), self.boolean(scope, depth - 1)
            return "(%s %s %s)" % (x[0], op, y[0]), "(%s %s %s)" % (x[1], op, y[1])
        x = self.boolean(scope, depth - 1)
        return "(!%s)" % x[0], "(!%s)" % x[1]

    def floating(self, info, scope, depth):
        v, c, bits = info
        r = self.r
        if depth <= 0 or r.random() < 0.2:
            names = [n for n, t in scope if t == v]
            if names and r.random() < 0.8:
                n = r.choice(names)
                return n, n
            lit = r.choice(["0.0", "1.0", "0.1", "2.5", "1.0e10", "3.14159265358979323846", "1.0e-30", "255.0", "%d.%d" % (r.randrange(1000000), r.randrange(1000000))])
            suffix = {32: "f", 64: "", 80: "L"}[bits]
            return "(%s as %s)" % (lit, v), "(%s%s)" % (lit, suffix)
        k = r.randrange(8)
        a = lambda: self.floating(info, scope, depth - 1)
        if k < 4:
            op = r.choice(["+", "-", "*", "/"])
            x, y = a(), a()
            return "(%s %s %s)" % (x[0], op, y[0]), "((%s)(%s %s %s))" % (c, x[1], op, y[1])
        if k == 4:
            x = a()
            return "(-%s)" % x[0], "(-%s)" % x[1]
        if k == 5:
            other = r.choice([f for f in FLOATS if f[0] != v])
            x = self.floating(other, scope, depth - 1)
            return "(%s as %s)" % (x[0], v), "((%s)%s)" % (c, x[1])
        if k == 6:
            other = r.choice(INTS)
            x = self.integer(other, scope, depth - 1)
            return "(%s as %s)" % (x[0], v), "((%s)%s)" % (c, x[1])
        x, y, p, q = a(), a(), a(), a()
        op = r.choice(["==", "!=", "<", "<=", ">", ">="])
        return ("(((%s %s %s) as int32) as %s)" % (x[0], op, y[0], v)), "((%s)(int32_t)(%s %s %s))" % (c, x[1], op, y[1])

    def statements(self, scope, ret, depth, indent, counter, loops):
        r = self.r
        mv, cc = [], []
        for _ in range(r.randrange(1, 5)):
            k = r.randrange(7)
            if k == 0 or not [n for n, t in scope if not t.startswith("arr:") and n.startswith("v")]:
                info = r.choice(INTS)
                e = self.integer(info, scope, depth)
                counter[0] += 1
                n = "v%d" % counter[0]
                mv.append("%s$var: %s %s <- %s;" % (indent, self.name(info[0]), n, e[0]))
                cc.append("%s%s %s = %s;" % (indent, info[1], n, e[1]))
                scope.append((n, info[0]))
            elif k in (1, 2):
                n, t = r.choice([(n, t) for n, t in scope if not t.startswith("arr:") and n.startswith("v")])
                info = [i for i in INTS if i[0] == t]
                if not info:
                    e = self.floating([f for f in FLOATS if f[0] == t][0], scope, depth)
                    mv.append("%s%s <- %s;" % (indent, n, e[0]))
                    cc.append("%s%s = %s;" % (indent, n, e[1]))
                    continue
                info = info[0]
                e = self.integer(info, scope, depth)
                op = r.choice(["<-", "+%", "&=", "|=", "^="])
                if op == "<-" or op == "+%":
                    mv.append("%s%s <- %s;" % (indent, n, e[0]) if op == "<-" else "%s%s <- %s +%% %s;" % (indent, n, n, e[0]))
                    cc.append("%s%s = %s;" % (indent, n, e[1]) if op == "<-" else "%s%s = (%s)(uint%d_t)((uint64_t)%s + (uint64_t)%s);" % (indent, n, info[1], info[2], n, e[1]))
                else:
                    mv.append("%s%s %s %s;" % (indent, n, op, e[0]))
                    cc.append("%s%s %s %s;" % (indent, n, op, e[1]))
            elif k == 3 and depth > 1:
                b = self.boolean(scope, depth - 1)
                m1, c1 = self.statements(list(scope), ret, depth - 1, indent + "    ", counter, loops)
                m2, c2 = self.statements(list(scope), ret, depth - 1, indent + "    ", counter, loops)
                mv += ["%s$if %s {" % (indent, b[0])] + m1 + ["%s} $else {" % indent] + m2 + ["%s}" % indent]
                cc += ["%sif (%s) {" % (indent, b[1])] + c1 + ["%s} else {" % indent] + c2 + ["%s}" % indent]
            elif k == 4 and depth > 1 and loops < 2:
                counter[0] += 1
                i = "i%d" % counter[0]
                n = r.randrange(1, 9)
                m1, c1 = self.statements(list(scope) + [(i, "int64")], ret, depth - 1, indent + "    ", counter, loops + 1)
                skip = r.randrange(0, n)
                mv += ["%s$var: int64 %s <- 0;" % (indent, i), "%s$while (%s < %d) {" % (indent, i, n), "%s    %s += 1;" % (indent, i),
                       "%s    $if (%s == %d) { $continue; }" % (indent, i, skip)] + m1 + ["%s}" % indent]
                cc += ["%sint64_t %s = 0;" % (indent, i), "%swhile (%s < %d) {" % (indent, i, n), "%s    %s += 1;" % (indent, i),
                       "%s    if (%s == %d) { continue; }" % (indent, i, skip)] + c1 + ["%s}" % indent]
            elif k == 5:
                arrays = [(n, t) for n, t in scope if t.startswith("arr:")]
                if arrays:
                    n, t = r.choice(arrays)
                    info = [i for i in INTS if i[0] == t[4:]][0]
                    idx = self.integer(INTS[7], scope, 1, True)
                    e = self.integer(info, scope, depth - 1)
                    mv.append("%s%s[(%s & 7) as int64] <- %s;" % (indent, n, idx[0], e[0]))
                    cc.append("%s%s[%s & 7] = %s;" % (indent, n, idx[1], e[1]))
            else:
                info = r.choice(INTS)
                sel = self.integer(info, scope, depth - 1)
                counter[0] += 1
                n = "v%d" % counter[0]
                arms_m, arms_c = [], []
                for case in r.sample(range(0, 8), r.randrange(1, 5)):
                    e = self.integer(info, scope, 1)
                    arms_m.append("%s    %d => { %s <- %s; }" % (indent, case, n, e[0]))
                    arms_c.append("%s    case %d: %s = %s; break;" % (indent, case, n, e[1]))
                e = self.integer(info, scope, 1)
                mv += ["%s$var: %s %s <- 0;" % (indent, info[0], n), "%s$match (%s & 7) {" % (indent, sel[0])] + arms_m + ["%s    _ => { %s <- %s; }" % (indent, n, e[0]), "%s}" % indent]
                cc += ["%s%s %s = 0;" % (indent, info[1], n), "%sswitch ((%s)(%s & 7)) {" % (indent, info[1], sel[1])] + arms_c + ["%s    default: %s = %s;" % (indent, n, e[1]), "%s}" % indent]
                scope.append((n, info[0]))
        return mv, cc

    def program(self, functions=12, calls=40):
        r = self.r
        mvc = ["$lang: 6;"]
        cfile = [PRELUDE_C]
        main = []
        decls = []
        for f in range(functions):
            is_float = r.random() < 0.3
            params = []
            for p in range(r.randrange(1, 11)):
                if is_float and r.random() < 0.6:
                    info = r.choice(FLOATS)
                else:
                    info = r.choice(INTS)
                params.append(("p%d" % p, info))
            ret = r.choice(FLOATS) if is_float else r.choice(INTS)
            scope = [(n, i[0]) for n, i in params]
            counter = [0]
            mbody, cbody = [], []
            for ai in range(r.randrange(0, 3)):
                info = r.choice(INTS)
                an = "a%d" % ai
                inits = [self.constant(info) for _ in range(8)]
                mbody.append("    $var: Arr[%s:8] %s <- [%s];" % (info[0], an, ", ".join(i[0] for i in inits)))
                cbody.append("    %s %s[8] = {%s};" % (info[1], an, ", ".join(i[1] for i in inits)))
                scope.append((an, "arr:" + info[0]))
            m1, c1 = self.statements(scope, ret, 4, "    ", counter, 0)
            mbody += m1
            cbody += c1
            if is_float:
                e = self.floating(ret, scope, 4)
            else:
                e = self.integer(ret, scope, 5)
            mbody.append("    $ret %s;" % e[0])
            cbody.append("    return %s;" % e[1])
            mp = ", ".join("%s %s" % (self.name(i[0]), n) for n, i in params)
            cp = ", ".join("%s %s" % (i[1], n) for n, i in params)
            mvc += ["$fn: m%d(%s) -> %s {" % (f, mp, ret[0])] + mbody + ["}"]
            cfile += ["%s c%d(%s) {" % (ret[1], f, cp)] + cbody + ["}"]
            decls.append('$extern: "C" $fn: c%d(%s) -> %s;' % (f, mp, ret[0]))
            for _ in range(calls // functions + 1):
                margs, cargs = [], []
                for n, i in params:
                    if len(i) == 4:
                        k = self.constant(i)
                        margs.append(k[0])
                    else:
                        value = r.choice([0.0, 1.0, -1.0, 0.5, 100.25, -7.75, 1e20, 3e-40, r.uniform(-1e6, 1e6), r.uniform(-1, 1)])
                        text = "%.17e" % abs(value)
                        margs.append("(%s%s as %s)" % ("-" if value < 0 else "", text, i[0]))
                main.append((f, ", ".join(margs), ret))
        mvc += decls
        # arguments pass through variables so that nothing is known when compiling
        mvc += ["$var: uint64 wrong;",
                "$fn: say(int64 n) -> void {",
                "    $var: Arr[uint8:24] t;",
                "    $var: int64 k <- 23;",
                "    $var: int64 x <- n;",
                "    t[k] <- 10;",
                "    $loop { k -= 1; t[k] <- (48 + x % 10) as uint8; x <- x // 10; $if (x == 0) { $break; } }",
                "    $sys_write(1, &t[k], 24 - k);",
                "}",
                "$fn: same(ptr a, ptr b, int64 n, int64 which) -> void {",
                "    $var: int64 i <- 0;",
                "    $while (i < n) {",
                "        $if (load_u8(a + i) != load_u8(b + i)) { $sys_write(1, \"differs at call \", 16); say(which); wrong += 1; $ret; }",
                "        i += 1;",
                "    }",
                "}"]
        for k, (f, args, ret) in enumerate(main):
            size = 10 if ret[0] == "float80" else ret[2] // 8
            mvc += ["$fn: call%d() -> void {" % k,
                    "    $var: %s x <- m%d(%s);" % (ret[0], f, args),
                    "    $var: %s y <- 0 as %s;" % (ret[0], ret[0]),
                    "    $unsafe { y <- c%d(%s); }" % (f, args),
                    # IEEE leaves the sign and payload of a NaN open, and clang folds constant ones its own way
                    "    $if (x != x && y != y) { $ret; }" if ret[0].startswith("float") else "",
                    "    same(&x as ptr, &y as ptr, %d, %d);" % (size, k),
                    "}"]
        mvc += ["$fn: main() -> int64 {"] + ["    call%d();" % k for k in range(len(main))] + ["    $if (wrong != 0) { $ret 1; }", "    $ret 0;", "}"]
        return "\n".join(mvc) + "\n", "\n".join(cfile) + "\n", len(main)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("mvc")
    ap.add_argument("scratch")
    ap.add_argument("--programs", type=int, default=50)
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--checks", default="on")
    ap.add_argument("--keep", action="store_true")
    a = ap.parse_args()
    os.makedirs(a.scratch, exist_ok=True)
    failed = []
    calls = 0
    for n in range(a.seed, a.seed + a.programs):
        text, ctext, count = Gen(random.Random(n)).program()
        base = os.path.join(a.scratch, "p%d" % n)
        with open(base + ".vtra", "w") as f:
            f.write(text)
        with open(base + ".c", "w") as f:
            f.write(ctext)
        steps = [["clang", "-O1", "-ffp-contract=off", "-ffreestanding", "-fno-pic", "-fno-stack-protector", "-fwrapv", "-w", "-c", base + ".c", "-o", base + ".o"],
                 [a.mvc, "build", "--checks=" + a.checks, base + ".vtra", "-o", base + ".vbf"],
                 [os.environ.get("VTRA_LOWER", os.path.join(os.environ.get("VETRA_ROOT", "."), "bin", "vtra_lower")), "build", base + ".vbf", base + ".o", "-o", base + ".bin"],
                 [base + ".bin"]]
        problem = None
        for cmd in steps:
            try:
                p = subprocess.run(cmd, capture_output=True, timeout=120 if cmd is not steps[-1] else 20)
            except subprocess.TimeoutExpired:
                problem = "timeout: " + cmd[0]
                break
            if p.returncode != 0:
                problem = "status %d of %s: %s" % (p.returncode, os.path.basename(cmd[0]), (p.stdout + p.stderr).decode(errors="replace")[:400])
                break
        calls += count
        if problem:
            failed.append(n)
            print("FAIL program %d: %s" % (n, problem))
            if len(failed) >= 10:
                break
        elif not a.keep:
            for ext in (".vtra", ".c", ".o", ".bin"):
                os.unlink(base + ext)
    print("differential: %d programs, %d compared calls, %d failed" % (n - a.seed + 1, calls, len(failed)))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
