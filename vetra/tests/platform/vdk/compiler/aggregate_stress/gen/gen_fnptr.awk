# gen_fnptr.awk : function pointers through variables, arrays, struct fields, parameters, results and pointers to pointers, with by-value struct
# arguments and results. Variables: OUT, COUNT, SEED0, PRELUDE, CORRUPT. The awk model replays every call with the same arithmetic (values below 2^30).
function ostore(f, s) { if (CORRUPT != "" && !CDONE) { s = s "x"; CDONE = 1 } printf "%s", s > f }
function getline_all(f,   l) { PRE = ""; while ((getline l < f) > 0) PRE = PRE l "\n"; close(f) }
function fval(k, x) { return (x * FA[k] + FB[k]) % M }
function sapply(k, d) { # St in globals SA SB ST_
    SA = (SA * GA[k] + d) % M; SB = (SB * GB[k] + SA) % M; ST_ = (ST_ + k) % 251
}
function one(seed,   K, NS, k, src, i, ex, body, x, j, op, v, name, slot, d, stfn, nexp, t) {
    srnd(seed); M = 1000003
    K = 4 + rnd(8); NS = 2 + rnd(4)
    src = PRE "$struct:St { int64 a; int64 b; uint8 tag; }\n"
    for (k = 0; k < K; k++) { FA[k] = 1 + rnd(999); FB[k] = rnd(1000); src = src "$fn:\"f" k "\"(int64 x) -> int64 { $ret (x * " FA[k] " + " FB[k] ") % " M "; }\n" }
    for (k = 0; k < NS; k++) { GA[k] = 1 + rnd(999); GB[k] = 1 + rnd(999)
        src = src "$fn:\"g" k "\"(St s, int64 d) -> St {\n    s.a <- (s.a * " GA[k] " + d) % " M ";\n    s.b <- (s.b * " GB[k] " + s.a) % " M ";\n    s.tag <- (((s.tag as int64) + " k ") % 251) as uint8;\n    $ret s;\n}\n" }
    src = src "$struct:Op { $fn(int64) -> int64 f; $fn(St, int64) -> St g; int64 w; }\n"
    src = src "$static: int64 cnt;\n$static: Arr[$fn(int64) -> int64:" K "] stab <- [" ftab(K) "];\n"
    src = src "$static: Op sop <- Op { f: &f0, g: &g0, w: 5 };\n"
    src = src "$fn:\"pickf\"(int64 i) -> $fn(int64) -> int64 {\n    cnt <- cnt * 10 + 2;\n    $switch (i) {\n"
    for (k = 0; k < K; k++) src = src "        $case " k ": { $ret &f" k "; }\n"
    src = src "        else: { $ret &f0; }\n    }\n    $ret &f0;\n}\n"
    src = src "$fn:\"bump\"(int64 d) -> int64 { cnt <- cnt * 10 + d; $ret d; }\n"
    src = src "$fn:\"apply\"($fn(int64) -> int64 fn, int64 x) -> int64 { $ret fn(fn(x)); }\n"
    src = src "$fn:\"applys\"($fn(St, int64) -> St fn, St s) -> St { $ret fn(fn(s, 3), 4); }\n"
    src = src "$fn:\"mkop\"(int64 w) -> Op { $ret Op { f: &f1, g: &g1, w: w }; }\n"
    src = src "$fn:\"dumps\"(St s) -> int64 { put_i64(s.a); put_sp(); put_i64(s.b); put_sp(); put_i64(s.tag as int64); put_nl(); $ret 0; }\n"
    body = "    $var: $fn(int64) -> int64 cur <- &f0;\n    $var: $fn(int64) -> int64 pp <- &f1;\n    $var: &$fn(int64) -> int64 ppp <- &pp;\n    $var: Arr[Op:" NS "] ops;\n"
    for (k = 0; k < NS; k++) body = body "    ops[" k "] <- Op { f: &f" (k % K) ", g: &g" k ", w: " k " };\n"
    body = body "    $var: St st <- St { a: 11, b: 13, tag: 17 };\n    $var: int64 v <- 5;\n"
    v = 5; SA = 11; SB = 13; ST_ = 17; ex = ""; cur = 0
    nops = 10 + rnd(25)
    for (j = 0; j < nops; j++) {
        op = rnd(11)
        if (op == 0) { k = rnd(K); body = body "    v <- stab[" k "](v);\n"; v = fval(k, v) }
        else if (op == 1) { k = rnd(K); body = body "    cur <- &f" k ";\n"; cur = k }
        else if (op == 2) { body = body "    v <- cur(v);\n"; v = fval(cur, v) }
        else if (op == 3) { k = rnd(NS); body = body "    st <- ops[" k "].g(st, v);\n"; sapply(k, v) }
        else if (op == 4) { k = rnd(K); body = body "    v <- pickf(" k ")(v);\n"; v = fval(k, v) }
        else if (op == 5) { k = rnd(K); body = body "    v <- apply(&f" k ", v);\n"; v = fval(k, fval(k, v)) }
        else if (op == 6) { k = rnd(NS); body = body "    st <- applys(&g" k ", st);\n"; sapply(k, 3); sapply(k, 4) }
        else if (op == 7) { body = body "    v <- mkop(v).f(v);\n"; v = fval(1 % K, v) }
        else if (op == 8) { body = body "    st <- mkop(v).g(st, 1);\n"; sapply(1 % NS, 1) }
        else if (op == 9) { k = rnd(K); body = body "    pp <- &f" k ";\n    v <- (*ppp)(v);\n"; v = fval(k, v) }
        else { k = rnd(NS); body = body "    v <- ops[" k "].f(v) + sop.w;\n"; v = fval(k % K, v) + 5; v = v % M; body = body "    v <- v % " M ";\n" }
        body = body "    put_i64(v); put_sp(); dumps(st);\n"
        ex = ex v " " SA " " SB " " ST_ "\n"
    }
    # evaluation order: argument calls first, then the callee expression
    d = 1 + rnd(8); e = 1 + rnd(8)
    body = body "    cnt <- 0;\n    v <- pickf(0)(bump(" d "));\n    put_i64(cnt); put_nl();\n"
    ex = ex ((d * 10 + 2)) "\n"
    body = body "    $var: Op so <- sop;\n    put_i64(so.f(7) + so.w); put_sp(); st <- so.g(St { a: 1, b: 2, tag: 3 }, 4); dumps(st);\n"
    SA = 1; SB = 2; ST_ = 3; sapply(0, 4)
    ex = ex ((fval(0, 7) + 5) " " SA " " SB " " ST_ "\n")
    src = src "$fn:\"main\"() -> int64 {\n" body "    $ret 0;\n}\n"
    name = OUT "/fnptr_" seed
    printf "%s", src > (name ".vtra"); close(name ".vtra")
    ostore(name ".out", ex); close(name ".out")
}
function ftab(K,   s, k) { s = ""; for (k = 0; k < K; k++) s = s (k ? ", " : "") "&f" k; return s (chance(40) ? "," : "") }
BEGIN { getline_all(PRELUDE); for (n = 0; n < COUNT; n++) one(SEED0 + n) }
