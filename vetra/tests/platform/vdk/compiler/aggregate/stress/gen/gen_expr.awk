# gen_expr.awk : random nested call expressions: calls with scalar and by-value struct arguments inside arithmetic, struct literals and call results as
# arguments, direct calls and calls through pointer variables, so that the number of pending temporaries at every call varies.
# Variables: OUT, COUNT, SEED0, PRELUDE, CORRUPT. Oracle: awk evaluates the same tree (all values below 1009 after each operation).
function ostore(f, s) { if (CORRUPT != "" && !CDONE) { s = s "x"; CDONE = 1 } printf "%s", s > f }
function getline_all(f,   l) { PRE = ""; while ((getline l < f) > 0) PRE = PRE l "\n"; close(f) }
# scalar expression: returns "text" SUBSEP value
function sexpr(d,   r, k, op, l, rr, lp, rp, args, vals, i, n, s, t, v, name, c, a, parts) {
    c = rnd(100)
    if (d <= 0 || c < 18) { v = rnd(1009); return v SUBSEP v }
    if (c < 36) { l = sexpr(d - 1); split(l, lp, SUBSEP); rr = sexpr(d - 1); split(rr, rp, SUBSEP); op = rnd(2)
        v = op == 0 ? (lp[2] + rp[2]) % 1009 : (lp[2] * rp[2]) % 1009
        return "((" lp[1] (op == 0 ? " + " : " * ") rp[1] ") % 1009)" SUBSEP v }
    if (c < 44) { return "pv.a" SUBSEP 3 }
    if (c < 50) { a = pexpr(d - 1); split(a, parts, SUBSEP); return "(" parts[1] ").b" SUBSEP PB }
    k = rnd(NFN); n = NAR[k]; s = ""; delete vals
    for (i = 0; i < n; i++) {
        if (KIND[k, i] == 0) { t = sexpr(d - 1); split(t, parts, SUBSEP); s = s (i ? ", " : "") parts[1]; vals[i] = parts[2] }
        else { t = pexpr(d - 1); split(t, parts, SUBSEP); s = s (i ? ", " : "") parts[1]; vals[i] = PA + 3 * PB; }
    }
    # value of the callee: constant + weighted sum
    v = CK[k]
    for (i = 0; i < n; i++) v += (i + 1) * vals[i]
    v = v % 1009
    name = chance(30) ? "fp" k : "h" k
    return name "(" s ")" SUBSEP v
}
# pair expression: sets PA, PB, returns text SUBSEP 0
function pexpr(d,   c, l, r, lp, rp, ea, eb, parts) {
    c = rnd(100)
    if (d <= 0 || c < 25) { PA = 3; PB = 5; return "pv" SUBSEP 0 }
    l = sexpr(d - 1); split(l, lp, SUBSEP); r = sexpr(d - 1); split(r, rp, SUBSEP)
    ea = lp[2]; eb = rp[2]
    if (c < 55) { PA = ea; PB = eb; return "Pair { a: " lp[1] ", b: " rp[1] " }" SUBSEP 0 }
    if (c < 80) { PA = ea; PB = eb; return "mkp(" lp[1] ", " rp[1] ")" SUBSEP 0 }
    if (c < 90) { PA = eb; PB = ea; return "Pair { b: " lp[1] ", a: " rp[1] ", }" SUBSEP 0 }
    PA = ea; PB = eb; return "pid(Pair { a: " lp[1] ", b: " rp[1] " })" SUBSEP 0
}
function one(seed,   src, k, i, n, ex, parts, e, body) {
    srnd(seed)
    NFN = 3 + rnd(6)
    src = PRE "$struct:Pair { int64 a; int64 b; }\n$fn:\"mkp\"(int64 a, int64 b) -> Pair { $ret Pair { a: a % 1009, b: b % 1009 }; }\n$fn:\"pid\"(Pair p) -> Pair { $ret p; }\n"
    for (k = 0; k < NFN; k++) {
        n = rnd(9); NAR[k] = n; CK[k] = rnd(50)
        src = src "$fn:\"h" k "\"("
        for (i = 0; i < n; i++) { KIND[k, i] = chance(35); src = src (i ? ", " : "") (KIND[k, i] ? "Pair" : "int64") " a" i }
        src = src ") -> int64 {\n    $var: int64 s <- " CK[k] ";\n"
        for (i = 0; i < n; i++) src = src "    s <- s + " (i + 1) " * " (KIND[k, i] ? "(a" i ".a + 3 * a" i ".b)" : "a" i) ";\n"
        src = src "    $ret s % 1009;\n}\n"
    }
    body = "    $var: Pair pv <- Pair { a: 3, b: 5 };\n"
    for (k = 0; k < NFN; k++) {
        body = body "    $var: $fn("
        for (i = 0; i < NAR[k]; i++) body = body (i ? ", " : "") (KIND[k, i] ? "Pair" : "int64")
        body = body ") -> int64 fp" k " <- &h" k ";\n"
    }
    ex = ""
    for (e = 0; e < 8; e++) {
        r = sexpr(4 + rnd(2)); split(r, parts, SUBSEP)
        body = body "    put_i64(" parts[1] "); put_nl();\n"
        ex = ex parts[2] "\n"
    }
    src = src "$fn:\"main\"() -> int64 {\n" body "    $ret 0;\n}\n"
    name = OUT "/expr_" seed
    printf "%s", src > (name ".vtra"); close(name ".vtra")
    ostore(name ".out", ex); close(name ".out")
}
BEGIN { getline_all(PRELUDE); for (n = 0; n < COUNT; n++) one(SEED0 + n) }
