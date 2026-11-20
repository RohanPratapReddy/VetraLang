# gen_big.awk : by-value pass, return, copy and array/field storage of large structs (1 .. 4096 bytes and odd alignments).
# Variables: OUT, SEED0, PRELUDE, CORRUPT. One program per (target size, layout) pair; sums and layout come from awk.
function rup(x, a) { return int((x + a - 1) / a) * a }
function ostore(f, s) { if (CORRUPT != "" && !CDONE) { s = s "x"; CDONE = 1 } printf "%s", s > f }
function sumof(k, L, mul,   i, s) { s = 0; for (i = 0; i < L; i++) s += ((i * 7 + k) % 251) * mul; return s }
function gen(tag, ht, et, tt, L,    hs, es, ts, off, al, size, mul, src, ex, k1, k2, cn) {
    hs = SZ[ht]; es = SZ[et]; ts = SZ[tt]
    al = hs; if (es > al) al = es; if (ts > al) al = ts
    off = rup(hs, es); off += es * L; off = rup(off, ts); off += ts; size = rup(off, al)
    mul = MUL[et]
    k1 = 3 + rnd(200); k2 = 5 + rnd(200)
    src = PRE
    src = src "$struct:B { " ht " h; Arr[" et ":" L "] d; " tt " t; }\n"
    src = src "$struct:W { uint8 c0; B b; uint8 c1; }\n"
    src = src "$fn:\"fill\"(&B p, int64 k) -> int64 {\n    $var: int64 i <- 0;\n    $while (i < " L ") { p.d[i] <- (((i * 7 + k) % 251) * " mul ") as " et "; i <- i + 1; }\n    p.h <- 77; p.t <- 99;\n    $ret 0;\n}\n"
    src = src "$fn:\"sum\"(B b) -> int64 {\n    $var: int64 i <- 0;\n    $var: int64 s <- 0;\n    $while (i < " L ") { s <- s + (b.d[i] as int64); i <- i + 1; }\n    $ret s;\n}\n"
    src = src "$fn:\"clobber\"(B b, int64 k) -> int64 {\n    fill(&b, k);\n    b.h <- 1; b.t <- 2;\n    $ret sum(b) + (b.h as int64) * 1000000000000 + (b.t as int64) * 1000000000000000;\n}\n"
    src = src "$fn:\"make\"(int64 k) -> B {\n    $var: B b;\n    fill(&b, k);\n    $ret b;\n}\n"
    src = src "$fn:\"relay\"(B b, B c, int64 which) -> B {\n    $if (which == 0) { $ret b; }\n    $ret c;\n}\n"
    src = src "$fn:\"main\"() -> int64 {\n"
    src = src "    $var: B a <- make(" k1 ");\n    $var: B c <- a;\n    $var: W w;\n    $var: Arr[B:3] arr;\n"
    src = src "    w.c0 <- 165; w.c1 <- 90;\n    w.b <- a;\n    arr[1] <- a;\n    arr[2] <- relay(arr[1], c, 1);\n    arr[0] <- relay(arr[1], c, 0);\n"
    src = src "    put_i64(clobber(a, " k2 ")); put_nl();\n"
    src = src "    put_i64(sum(a)); put_sp(); put_i64(sum(c)); put_sp(); put_i64(sum(w.b)); put_sp(); put_i64(sum(arr[0])); put_sp(); put_i64(sum(arr[1])); put_sp(); put_i64(sum(arr[2])); put_nl();\n"
    src = src "    put_i64(w.c0 as int64); put_sp(); put_i64(w.c1 as int64); put_sp(); put_i64(a.h as int64); put_sp(); put_i64(a.t as int64); put_sp(); put_i64(arr[2].h as int64); put_sp(); put_i64(w.b.t as int64); put_nl();\n"
    src = src "    a <- a;\n    put_i64(sum(a)); put_nl();\n"
    src = src "    put_i64($sizeof(B)); put_sp(); put_i64($alignof(B)); put_sp(); put_i64($sizeof(W)); put_nl();\n"
    src = src "    $ret 0;\n}\n"
    ex = (sumof(k2, L, mul) + 1 * 1000000000000 + 2 * 1000000000000000) "\n"
    ex = ex sumof(k1, L, mul) " " sumof(k1, L, mul) " " sumof(k1, L, mul) " " sumof(k1, L, mul) " " sumof(k1, L, mul) " " sumof(k1, L, mul) "\n"
    ex = ex "165 90 77 99 77 99\n" sumof(k1, L, mul) "\n"
    wal = al; if (wal < 1) wal = 1
    wsz = rup(rup(1, al) + size + 1, al)
    ex = ex size " " al " " wsz "\n"
    name = OUT "/big_" tag
    printf "%s", src > (name ".vtra"); close(name ".vtra")
    ostore(name ".out", ex); close(name ".out")
}
BEGIN {
    srnd(SEED0)
    getline_all(PRELUDE)
    n = split("uint8 uint16 uint32 uint64", TN, " ")
    SZ["uint8"] = 1; SZ["uint16"] = 2; SZ["uint32"] = 4; SZ["uint64"] = 8
    MUL["uint8"] = 1; MUL["uint16"] = 257; MUL["uint32"] = 16843009; MUL["uint64"] = 1000003
    ns = split("1 2 3 4 5 7 8 9 15 16 17 31 32 33 63 64 65 127 128 129 255 256 257 511 512 513 1023 1024 1025 2047 2048 2049 3000 4095 4096", TL, " ")
    for (i = 1; i <= ns; i++) {
        target = TL[i]
        ht = TN[1 + rnd(4)]; et = TN[1 + rnd(4)]; tt = TN[1 + rnd(4)]
        L = int(target / SZ[et]); if (L < 1) L = 1
        gen("t" target "_" ht "_" et "_" tt, ht, et, tt, L)
    }
    # odd alignments: byte element arrays of odd lengths with wide head and tail
    for (i = 1; i <= 24; i++) {
        L = 1 + rnd(4096)
        gen("odd" i "_" L, "uint8", "uint8", "uint64", L)
    }
}
function getline_all(f,   l) { PRE = ""; while ((getline l < f) > 0) PRE = PRE l "\n"; close(f) }
