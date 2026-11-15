# gen_params.awk : functions with 1 .. 255 parameters that mix scalars and by-value structs, called directly, through function pointers (also a
# pointer held in a struct), with nested calls as arguments and with a struct result (hidden result pointer). Variables: OUT, SEED0, PRELUDE, CORRUPT.
# Oracle: the result of f is the sum of index * weight, computed here with the weights stated in the generated source.
function ostore(f, s) { if (CORRUPT != "" && !CDONE) { s = s "x"; CDONE = 1 } printf "%s", s > f }
function getline_all(f,   l) { PRE = ""; while ((getline l < f) > 0) PRE = PRE l "\n"; close(f) }
function typename(k) { return k == 1 ? "int64" : k == 2 ? "int8" : k == 3 ? "uint16" : k == 4 ? "Pair" : k == 5 ? "Odd" : "Quad" }
function contrib(k, i, v1, v2, v3,   w) {
    # weight of parameter i: i; scalars v1, Pair a + 2b, Odd a + b + c, Quad a + b + c + d
    if (k <= 3) return i * v1
    if (k == 4) return i * (v1 + 2 * v2)
    if (k == 5) return i * (v1 + v2 + v3)
    return i * (v1 + v2 + v3 + 14)
}
function gen(n, mode,    i, k, src, ex, sig, body, args, tot, v1, v2, v3, fsig, ptr, name, inner, pre) {
    src = PRE "$struct:Pair { int64 a; int64 b; }\n$struct:Odd { uint8 a; uint16 b; uint8 c; }\n$struct:Quad { int32 a; int64 b; uint8 c; int16 d; }\n$struct:R { int64 s; int64 n; }\n"
    sig = ""; body = ""; args = ""; tot = 0; fsig = ""
    for (i = 1; i <= n; i++) {
        k = 1 + rnd(6)
        if (mode == "scalars") k = 1 + rnd(3)
        if (mode == "structs") k = 4 + rnd(3)
        v1 = 1 + rnd(90); v2 = 1 + rnd(90); v3 = 1 + rnd(90)
        sig = sig (i > 1 ? ", " : "") typename(k) " p" i
        fsig = fsig (i > 1 ? ", " : "") typename(k)
        if (k <= 3) { body = body "    s <- s + " i " * (p" i " as int64);\n"; a = v1 }
        else if (k == 4) body = body "    s <- s + " i " * (p" i ".a + 2 * p" i ".b);\n"
        else if (k == 5) body = body "    s <- s + " i " * ((p" i ".a as int64) + (p" i ".b as int64) + (p" i ".c as int64));\n"
        else body = body "    s <- s + " i " * ((p" i ".a as int64) + p" i ".b + (p" i ".c as int64) + (p" i ".d as int64) + 7);\n"
        # argument text: literal, variable copy, or a call result
        if (k <= 3) args = args (i > 1 ? ", " : "") v1
        else if (k == 4) { c = rnd(3); args = args (i > 1 ? ", " : "") (c == 0 ? "Pair { a: " v1 ", b: " v2 " }" : c == 1 ? "mkpair(" v1 ", " v2 ")" : "Pair { b: " v2 ", a: " v1 ", }") }
        else if (k == 5) { c = rnd(2); args = args (i > 1 ? ", " : "") (c == 0 ? "Odd { a: " v1 ", b: " v2 ", c: " v3 " }" : "mkodd(" v1 ", " v2 ", " v3 ")") }
        else args = args (i > 1 ? ", " : "") "Quad { a: " v1 ", b: " v2 ", c: " v3 ", d: 7 }"
        if (k == 6) { v1 = v1; }
        tot += contrib(k, i, v1, v2, v3)
        KS[i] = k
    }
    src = src "$fn:\"mkpair\"(int64 a, int64 b) -> Pair { $ret Pair { a: a, b: b }; }\n$fn:\"mkodd\"(uint8 a, uint16 b, uint8 c) -> Odd { $ret Odd { a: a, b: b, c: c }; }\n"
    src = src "$fn:\"f\"(" sig ") -> int64 {\n    $var: int64 s <- 0;\n" body "    $ret s;\n}\n"
    src = src "$fn:\"g\"(" sig ") -> R {\n    $var: int64 s <- f(" pnames(n) ");\n    $ret R { s: s, n: " n " };\n}\n"
    src = src "$struct:Holder { int64 tag; $fn(" fsig ") -> int64 fp; }\n"
    src = src "$fn:\"main\"() -> int64 {\n"
    src = src "    $var: $fn(" fsig ") -> int64 p <- &f;\n    $var: Holder h <- Holder { tag: 9, fp: &f };\n"
    src = src "    put_i64(f(" args ")); put_nl();\n"
    src = src "    put_i64(p(" args ")); put_nl();\n"
    src = src "    put_i64(h.fp(" args ")); put_nl();\n"
    src = src "    $var: R r <- g(" args ");\n    put_i64(r.s); put_sp(); put_i64(r.n); put_nl();\n"
    src = src "    $var: Arr[$fn(" fsig ") -> int64:2] tbl <- [&f, &f];\n    put_i64(tbl[1](" args ")); put_nl();\n"
    src = src "    put_i64(g(" args ").s + 1); put_nl();\n"
    src = src "    $ret 0;\n}\n"
    ex = tot "\n" tot "\n" tot "\n" tot " " n "\n" tot "\n" (tot + 1) "\n"
    name = OUT "/params_" mode "_" n
    printf "%s", src > (name ".vtra"); close(name ".vtra")
    ostore(name ".out", ex); close(name ".out")
}
function pnames(n,   i, s) { s = ""; for (i = 1; i <= n; i++) s = s (i > 1 ? ", " : "") "p" i; return s }
BEGIN {
    srnd(SEED0)
    getline_all(PRELUDE)
    nn = split("1 2 3 5 6 7 8 9 12 16 31 63 127 128 200 254 255", NL, " ")
    for (i = 1; i <= nn; i++) { gen(NL[i], "mixed"); gen(NL[i], "structs"); gen(NL[i], "scalars") }
    # too many parameters: exact diagnostic (line of the 256th parameter's function name is the declaration line)
    for (i = 256; i <= 258; i++) {
        s = ""; for (j = 1; j <= i; j++) s = s (j > 1 ? ", " : "") "int64 p" j
        name = OUT "/params_reject_" i
        printf "$fn:\"f\"(%s) -> int64 { $ret 0; }\n$fn:\"main\"() -> int64 { $ret 0; }\n", s > (name ".vtra"); close(name ".vtra")
        printf "ERR_BOOT_001\t-\t1\tmore than 255 parameters\n" > (name ".rej"); close(name ".rej")
    }
}
