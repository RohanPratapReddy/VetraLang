#!/usr/bin/env python3
"""Every checked integer operation and conversion of every integer type at its edges: the result and the trap are compared with exact
arithmetic. One program per type is generated into the scratch folder and run once per case.

usage: traps.py MVC SCRATCH
"""
import os
import subprocess
import sys

TYPES = [("int8", 8, True), ("int16", 16, True), ("int32", 32, True), ("int64", 64, True),
         ("uint8", 8, False), ("uint16", 16, False), ("uint32", 32, False), ("uint64", 64, False)]
OPS = ["add", "sub", "mul", "div", "rem", "shl", "shr", "neg", "wadd", "wsub", "wmul", "lt", "to_f64", "to_f32", "to_f80", "from_f64", "from_f32", "from_f80"]


def bounds(bits, signed):
    return (-(1 << (bits - 1)), (1 << (bits - 1)) - 1) if signed else (0, (1 << bits) - 1)


def wrap(v, bits, signed):
    v &= (1 << bits) - 1
    if signed and v >= 1 << (bits - 1):
        v -= 1 << bits
    return v


def program(t, bits, signed):
    lines = ["$lang: 6;",
             "$fn: number(ptr s) -> uint64 {",
             "    $var: uint64 n <- 0;",
             "    $var: int64 i <- 0;",
             "    $var: bool minus <- load_u8(s) == 45;",
             "    $if (minus) { i <- 1; }",
             "    $while (load_u8(s + i) != 0) { n <- n *% 10 +% ((load_u8(s + i) - 48) as uint64); i += 1; }",
             "    $if (minus) { n <- 0 -% n; }",
             "    $ret n;",
             "}",
             "$fn: say(uint64 v) -> void {",
             "    $var: Arr[uint8:24] t;",
             "    $var: int64 k <- 23;",
             "    $var: uint64 x <- v;",
             "    t[k] <- 10;",
             "    $loop { k -= 1; t[k] <- (48 + x % 10) as uint8; x <- x // 10; $if (x == 0) { $break; } }",
             "    $sys_write(1, &t[k], 24 - k);",
             "}",
             "$fn: main(int64 argc, ptr argv) -> int64 {",
             "    $var: uint64 op <- number(load_i64(argv + 8) as ptr);",
             "    $var: %s a <- number(load_i64(argv + 16) as ptr) as %s;" % (t, t),
             "    $var: %s b <- number(load_i64(argv + 24) as ptr) as %s;" % (t, t),
             "    $var: %s r <- 0;" % t,
             "    $match op {"]
    body = {"add": "r <- a + b;", "sub": "r <- a - b;", "mul": "r <- a * b;", "div": "r <- a // b;", "rem": "r <- a % b;",
            "shl": "r <- a <&s b;", "shr": "r <- a >&s b;", "neg": "r <- -a;" if signed else "r <- ~a;", "wadd": "r <- a +% b;", "wsub": "r <- a -% b;", "wmul": "r <- a *% b;",
            "lt": "r <- (a < b) as %s;" % t,
            "to_f64": "$var: float64 f <- a as float64; say(load_u64(&f as ptr)); $ret 0;",
            "to_f32": "$var: float32 f <- a as float32; say(load_u32(&f as ptr) as uint64); $ret 0;",
            "to_f80": "$var: float80 f <- a as float80; say(load_u64(&f as ptr)); say(load_u16(&f as ptr + 8) as uint64); $ret 0;",
            "from_f64": "$var: uint64 w <- number(load_i64(argv + 16) as ptr); r <- (*(&w as ptr as *float64)) as %s;" % t,
            "from_f32": "$var: uint64 w <- number(load_i64(argv + 16) as ptr); r <- (*(&w as ptr as *float32)) as %s;" % t,
            "from_f80": "$var: Arr[uint64:2] w <- [number(load_i64(argv + 16) as ptr), number(load_i64(argv + 24) as ptr)]; r <- (*(&w[0] as ptr as *float80)) as %s;" % t}
    for k, op in enumerate(OPS):
        lines.append("        %d => { %s }" % (k, body[op]))
    lines += ["        _ => { $ret 3; }", "    }", "    say(r as uint64);", "    $ret 0;", "}"]
    return "\n".join(lines) + "\n"


def expected(op, a, b, bits, signed):
    """(trap message or None, printed words)"""
    lo, hi = bounds(bits, signed)

    def checked(v):
        if v < lo or v > hi:
            return "integer overflow", None
        return None, [v]

    if op == "add":
        return checked(a + b)
    if op == "sub":
        return checked(a - b)
    if op == "mul":
        return checked(a * b)
    if op in ("div", "rem"):
        if b == 0:
            return "division by zero", None
        if signed and a == lo and b == -1 and op == "div":
            return "integer overflow", None
        return None, [a // b if op == "div" else a % b]
    if op in ("shl", "shr"):
        if b < 0 or b >= bits:
            return "shift count", None
        return None, [wrap(a << b, bits, signed) if op == "shl" else a >> b]
    if op == "neg":
        if signed:
            return checked(-a)
        return None, [wrap(~a, bits, signed)]
    if op == "wadd":
        return None, [wrap(a + b, bits, signed)]
    if op == "wsub":
        return None, [wrap(a - b, bits, signed)]
    if op == "wmul":
        return None, [wrap(a * b, bits, signed)]
    if op == "lt":
        return None, [int(a < b)]
    raise ValueError(op)


def nearest(v, precision):
    """(sign, mantissa with precision bits, exponent of its top bit) of the integer v rounded to nearest, ties to even"""
    sign = 1 if v < 0 else 0
    v = abs(v)
    if v == 0:
        return sign, 0, None
    top = v.bit_length() - 1
    if top < precision:
        return sign, v << (precision - 1 - top), top
    drop = top - precision + 1
    m, rest = v >> drop, v & ((1 << drop) - 1)
    half = 1 << (drop - 1)
    if rest > half or (rest == half and m & 1):
        m += 1
        if m >> precision:
            m >>= 1
            top += 1
    return sign, m, top


def ieee(v, precision, ebits):
    sign, m, top = nearest(v, precision)
    if top is None:
        return 0
    bias = (1 << (ebits - 1)) - 1
    return (sign << (ebits + precision - 1)) | ((top + bias) << (precision - 1)) | (m & ((1 << (precision - 1)) - 1))


def extended(v):
    sign, m, top = nearest(v, 64)
    if top is None:
        return [0, 0]
    return [m, (sign << 15) | (top + 16383)]


def from_float(op, value, bits, signed):
    import math
    lo, hi = bounds(bits, signed)
    if math.isnan(value) or math.isinf(value):
        return "floating value out of the range", None
    v = int(value)
    if v < lo or v > hi:
        return "floating value out of the range", None
    return None, [v]


def main():
    import struct
    mvc, scratch = sys.argv[1], sys.argv[2]
    os.makedirs(scratch, exist_ok=True)
    total = 0
    failed = 0
    for t, bits, signed in TYPES:
        base = os.path.join(scratch, "trap_" + t)
        with open(base + ".vtra", "w") as f:
            f.write(program(t, bits, signed))
        p = subprocess.run([mvc, "build", base + ".vtra", "-o", base + ".vbf"], capture_output=True, timeout=60)
        if p.returncode == 0:
            # mvc writes the container; vtra_lower (VTRA_LOWER, default bin/vtra_lower of VETRA_ROOT) makes the program
            lower = os.environ.get("VTRA_LOWER", os.path.join(os.environ.get("VETRA_ROOT", "."), "bin", "vtra_lower"))
            p = subprocess.run([lower, "build", base + ".vbf", "-o", base], capture_output=True, timeout=120)
        if p.returncode != 0:
            print("FAIL %s does not build: %s" % (t, p.stderr.decode()[:500]))
            failed += 1
            continue
        lo, hi = bounds(bits, signed)
        edges = sorted({lo, lo + 1, -1, 0, 1, 2, 3, 7, bits - 1, bits, bits + 1, hi // 2, hi // 2 + 1, hi - 1, hi, 10, -7} & set(range(0))
                       | {v for v in (lo, lo + 1, -1, 0, 1, 2, 3, 7, bits - 1, bits, bits + 1, hi // 2, hi // 2 + 1, hi - 1, hi, 10, -7, 1000003 % (hi + 1)) if lo <= v <= hi})
        cases = []
        for k, op in enumerate(OPS):
            if op.startswith("from_"):
                points = [0.0, -0.0, 0.5, -0.5, 1.9, -1.9, float(lo), float(hi), float(lo) - 1.0, float(hi) + 1.0, float(lo) - 0.5, float(hi) + 0.5,
                          2.0 ** 31, 2.0 ** 32, 2.0 ** 63, 2.0 ** 64, -(2.0 ** 63), 1e30, -1e30, float("inf"), float("-inf"), float("nan"),
                          2.0 ** 63 - 1024.0, 2.0 ** 64 - 2048.0, 127.0, 128.0, 255.0, 256.0, -128.0, -129.0, 32767.0, 32768.0, 65535.0, 65536.0]
                for x in points:
                    if op == "from_f64":
                        word = struct.unpack("<Q", struct.pack("<d", x))[0]
                        cases.append((k, op, word, 0, from_float(op, x, bits, signed)))
                    elif op == "from_f32":
                        y = struct.unpack("<f", struct.pack("<f", x))[0]
                        word = struct.unpack("<I", struct.pack("<f", y))[0]
                        cases.append((k, op, word, 0, from_float(op, y, bits, signed)))
                    else:
                        import math
                        if math.isnan(x):
                            w0, w1 = 0xC000000000000000, 0x7FFF
                        elif math.isinf(x):
                            w0, w1 = 0x8000000000000000, 0x7FFF | (0x8000 if x < 0 else 0)
                        elif x == int(x):
                            w0, w1 = extended(int(x))
                        else:
                            continue
                        cases.append((k, op, w0, w1, from_float(op, x, bits, signed)))
                continue
            for a in edges:
                if op.startswith("to_f"):
                    if op == "to_f64":
                        cases.append((k, op, a, 0, (None, [ieee(a, 53, 11)])))
                    elif op == "to_f32":
                        cases.append((k, op, a, 0, (None, [ieee(a, 24, 8)])))
                    else:
                        cases.append((k, op, a, 0, (None, extended(a))))
                    continue
                for b in (edges if op not in ("neg",) else [0]):
                    cases.append((k, op, a, b, expected(op, a, b, bits, signed)))
            if op.startswith("to_f"):
                big = [v for v in ((1 << 24) + 1, (1 << 24) + 3, (1 << 53) + 1, (1 << 53) + 3, (1 << 63) - 1, (1 << 63) + 1025, (1 << 64) - 1, 0x8000008000000001,
                                   -(1 << 53) - 1, -(1 << 24) - 3) if lo <= v <= hi]
                for a in big:
                    words = [ieee(a, 53, 11)] if op == "to_f64" else [ieee(a, 24, 8)] if op == "to_f32" else extended(a)
                    cases.append((k, op, a, 0, (None, words)))
        for k, op, a, b, (trap, words) in cases:
            total += 1
            p = subprocess.run([base, str(k), str(a), str(b)], capture_output=True, timeout=10)
            if trap:
                good = p.returncode == 101 and trap in p.stderr.decode()
            else:
                want = "".join("%d\n" % (w & ((1 << 64) - 1)) for w in words)
                good = p.returncode == 0 and p.stdout.decode() == want
            if not good:
                failed += 1
                if failed <= 25:
                    print("FAIL %s %s(%d, %d): status %d out %r err %r expected %s %s" % (t, op, a, b, p.returncode, p.stdout.decode(), p.stderr.decode(), trap, words))
    print("traps: %d cases, %d failed" % (total, failed))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
