# gen_enum.awk : randomized enums: explicit and implicit underlying types, negative discriminants, width boundaries, implicit continuation,
# switch over every variant, enum fields and arrays, casts, comparisons. Variables: OUT, COUNT, SEED0, PRELUDE, CORRUPT.
# Oracle: the underlying type is derived here from the stated rule (the smallest unsigned type that holds the discriminants, the smallest signed
# type when one is negative, the explicit suffix otherwise); sizes and layout from the natural layout rules.
function ostore(f, s) { if (CORRUPT != "" && !CDONE) { s = s "x"; CDONE = 1 } printf "%s", s > f }
function getline_all(f,   l) { PRE = ""; while ((getline l < f) > 0) PRE = PRE l "\n"; close(f) }
function rup(x, a) { return int((x + a - 1) / a) * a }
function implicit_type(mn, mx) {
    if (mn < 0) return (mn >= -128 && mx <= 127) ? "int8" : (mn >= -32768 && mx <= 32767) ? "int16" : (mn >= -2147483648 && mx <= 2147483647) ? "int32" : "int64"
    return (mx <= 255) ? "uint8" : (mx <= 65535) ? "uint16" : (mx <= 4294967295) ? "uint32" : "uint64"
}
function one(seed,   nv, i, j, t, ex, src, expl, ty, lo, hi, v, used, val, mn, mx, body, sw, hasel, k, sz, al, hsz, hal, name, form, last, ok, tn, sep) {
    srnd(seed)
    ntype = split("int8 uint8 int16 uint16 int32 uint32 int64 uint64", TY, " ")
    LO["int8"] = -128; HI["int8"] = 127; LO["uint8"] = 0; HI["uint8"] = 255; LO["int16"] = -32768; HI["int16"] = 32767
    LO["uint16"] = 0; HI["uint16"] = 65535; LO["int32"] = -2147483648; HI["int32"] = 2147483647; LO["uint32"] = 0; HI["uint32"] = 4294967295
    LO["int64"] = -9007199254740991; HI["int64"] = 9007199254740991; LO["uint64"] = 0; HI["uint64"] = 9007199254740991
    SZT["int8"] = 1; SZT["uint8"] = 1; SZT["int16"] = 2; SZT["uint16"] = 2; SZT["int32"] = 4; SZT["uint32"] = 4; SZT["int64"] = 8; SZT["uint64"] = 8
    nv = 1 + rnd(12)
    expl = chance(50); ty = TY[1 + rnd(ntype)]
    # draw values: boundary pool of the (explicit) type or of a random numeric pool
    delete used
    last = -1; mn = 1e18; mx = -1e18
    src = ""
    for (i = 0; i < nv; i++) {
        form = rnd(4)       # 0 explicit '=', 1 explicit '<-', 2 and 3 implicit continuation (not for the first when it cannot continue)
        if (i > 0 && form >= 2) { v = last + 1; if (expl && v > HI[ty]) form = 0 }
        if (i == 0 && form >= 2) { v = 0 }
        if (form < 2 || (i > 0 && v in used)) {
            ok = 0
            for (k = 0; k < 50 && !ok; k++) {
                j = rnd(8)
                if (expl) { lo = LO[ty]; hi = HI[ty] } else { lo = -300000; hi = 5000000000 }
                v = j == 0 ? lo : j == 1 ? hi : j == 2 ? 0 : j == 3 ? -1 : j == 4 ? 1 : int(lo + rnd(1000) * (hi - lo) / 1000)
                if (!expl && !chance(30) && v < 0) v = -v
                if (!(v in used) && v >= lo && v <= hi) ok = 1
            }
            if (!ok) { v = last + 1; form = 2 }
            if (v in used) { v = last + 1; while (v in used) v++ ; form = 0 }
            if (!expl && v > 4294967296) v = 4294967296
        }
        if (v in used) { v = last + 1; while (v in used) v++; form = 0 }
        used[v] = 1; VAL[i] = v; last = v
        if (v < mn) mn = v; if (v > mx) mx = v
        VFORM[i] = (i > 0 && form >= 2 && v == VAL[i - 1] + 1) ? 2 : (i == 0 && form >= 2 && v == 0) ? 2 : (form == 1 ? 1 : 0)
        if (VFORM[i] == 0 && i > 0 && form >= 2) VFORM[i] = 0
    }
    if (expl) { for (i = 0; i < nv; i++) if (VAL[i] < LO[ty] || VAL[i] > HI[ty]) { VAL[i] = LO[ty]; } }
    # recompute minimum, maximum (explicit values may have been clamped) and verify uniqueness
    mn = 1e18; mx = -1e18
    for (i = 0; i < nv; i++) { if (VAL[i] < mn) mn = VAL[i]; if (VAL[i] > mx) mx = VAL[i]; for (j = 0; j < i; j++) if (VAL[i] == VAL[j]) { VAL[i] = HI[expl ? ty : "uint32"] - i; VFORM[i] = 0 } }
    mn = 1e18; mx = -1e18
    for (i = 0; i < nv; i++) { if (VAL[i] < mn) mn = VAL[i]; if (VAL[i] > mx) mx = VAL[i] }
    tn = expl ? ty : implicit_type(mn, mx)
    src = "$enum: E" (expl ? " : " ty : "") " { "
    for (i = 0; i < nv; i++) {
        src = src (i ? ", " : "") "V" i
        # an implicit variant is written without a value only when it continues the previous one
        if (i > 0 && VAL[i] == VAL[i - 1] + 1 && VFORM[i] == 2) { }
        else if (i == 0 && VAL[i] == 0 && VFORM[i] == 2) { }
        else src = src (VFORM[i] == 1 ? " <- " : " = ") VAL[i]
    }
    src = src (chance(50) ? "," : "") " }\n"
    sz = SZT[tn]
    hal = sz; hsz = rup(rup(rup(1, sz) + sz, sz) + 1 > 0 ? 0 : 0, 1)
    off1 = rup(1, sz); off2 = off1 + sz; off3 = off2 + sz; hsz = rup(off3 + 1, sz)
    src = src "$struct:H { uint8 pre; E e; E f; uint8 post; }\n"
    src = src "$fn:\"idx\"(E e) -> int64 {\n    $switch (e) {\n"
    hasel = chance(30)
    for (i = 0; i < nv; i++) src = src "        $case E::V" i ": { $ret " (i * 3 + 1) "; }\n"
    if (hasel) src = src "        else: { $ret 99; }\n"
    src = src "    }\n    $ret 77;\n}\n"
    src = src "$fn:\"main\"() -> int64 {\n    $var: H h;\n    $var: Arr[E:" nv "] a;\n    $var: E cur <- E::V0;\n    $var: int64 hits <- 0;\n"
    ex = ""
    for (i = 0; i < nv; i++) {
        src = src "    put_i64(E::V" i " as int64); put_sp(); put_i64(idx(E::V" i ")); put_sp();\n"
        src = src "    h.e <- E::V" i "; h.f <- E::V" ((i + 1) % nv) "; h.pre <- 200; h.post <- 55; a[" i "] <- h.e;\n"
        src = src "    cur <- a[" i "];\n"
        src = src "    $if (cur == E::V" i ") { hits <- hits + 1; }\n    $if (cur != h.f) { hits <- hits + 10; }\n"
        src = src "    put_i64(h.e as int64); put_sp(); put_i64(h.f as int64); put_sp(); put_i64(h.pre as int64 + h.post as int64); put_nl();\n"
        ex = ex VAL[i] " " (i * 3 + 1) " " VAL[i] " " VAL[(i + 1) % nv] " 255\n"
    }
    hits = 0
    for (i = 0; i < nv; i++) { hits += 1; if (VAL[i] != VAL[(i + 1) % nv]) hits += 10 }
    # the hits counter accumulates over the loop of the generated statements, ending with the last values; the model adds per statement group
    src = src "    put_i64(hits); put_nl();\n"
    ex = ex hits "\n"
    src = src "    put_i64($sizeof(E)); put_sp(); put_i64($alignof(E)); put_sp(); put_i64($sizeof(H)); put_sp(); put_i64($alignof(H)); put_nl();\n"
    ex = ex sz " " sz " " hsz " " sz "\n"
    # array elements read back
    src = src "    $var: int64 i <- 0;\n    $var: int64 sum <- 0;\n    $while (i < " nv ") { sum <- sum + (a[i] as int64); i <- i + 1; }\n"
    sm = 0; big = 0; for (i = 0; i < nv; i++) { sm += VAL[i]; if (VAL[i] > 100000000000000 || VAL[i] < -100000000000000) big = 1 }
    # beyond 2^53 the awk sum is inexact: the program then sums the low halves only (the value modulo 2^32 is not used), so skip the check
    if (big) { src = src "    sum <- " nv ";\n"; sm = nv }
    src = src "    put_i64(sum); put_nl();\n"
    ex = ex sm "\n"
    src = src "    $ret 0;\n}\n"
    name = OUT "/enum_" seed
    printf "%s", PRE src > (name ".vtra"); close(name ".vtra")
    ostore(name ".out", ex); close(name ".out")
}
BEGIN { getline_all(PRELUDE); for (n = 0; n < COUNT; n++) one(SEED0 + n) }
