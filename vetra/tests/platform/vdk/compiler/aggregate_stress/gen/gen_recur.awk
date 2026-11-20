# gen_recur.awk : recursion with aggregates: struct passed and returned by value at every level (frames holding temporaries), mutual recursion
# with struct parameters, branching recursion returning structs. Variables: OUT, COUNT, SEED0, PRELUDE, CORRUPT. Oracle: awk replays the recurrences.
function ostore(f, s) { if (CORRUPT != "" && !CDONE) { s = s "x"; CDONE = 1 } printf "%s", s > f }
function getline_all(f,   l) { PRE = ""; while ((getline l < f) > 0) PRE = PRE l "\n"; close(f) }
function fibm(n,   a, b, i, t) { a = 0; b = 1; for (i = 0; i < n; i++) { t = (a + b) % M; a = b; b = t } return a }
function one(seed,   K, depth, src, ex, i, acc, n, padsum, name, c, ev, pad, cap) {
    srnd(seed); M = 1000003
    K = 1 + rnd(40)
    cap = int(3000000 / (32 * (K + 6))); depth = 1 + rnd(cap < 6000 ? cap : 6000)
    src = PRE "$struct:St { int64 acc; int64 n; Arr[int64:" K "] pad; }\n$struct:Pair { int64 a; int64 b; }\n"
    src = src "$fn:\"rec\"(St s, int64 n) -> St {\n    $if (n == 0) { $ret s; }\n    s.acc <- (s.acc * 31 + n) % " M ";\n    s.pad[n % " K "] <- s.pad[n % " K "] + n;\n    s.n <- s.n + 1;\n    $ret rec(s, n - 1);\n}\n"
    src = src "$fn:\"recup\"(St s, int64 n) -> St {\n    $if (n == 0) { $ret s; }\n    $var: St t <- recup(s, n - 1);\n    t.acc <- (t.acc * 17 + n) % " M ";\n    t.n <- t.n + 1;\n    $ret t;\n}\n"
    src = src "$fn:\"isev\"(Pair p, int64 n) -> int64 {\n    $if (n == 0) { $ret p.a; }\n    p.b <- p.b + 1;\n    $ret isod(p, n - 1);\n}\n$fn:\"isod\"(Pair p, int64 n) -> int64 {\n    $if (n == 0) { $ret p.b; }\n    p.a <- p.a + 2;\n    $ret isev(p, n - 1);\n}\n"
    src = src "$fn:\"fibp\"(int64 n) -> Pair {\n    $if (n == 0) { $ret Pair { a: 0, b: 1 }; }\n    $var: Pair q <- fibp(n - 1);\n    $ret Pair { a: q.b, b: (q.a + q.b) % " M " };\n}\n"
    src = src "$fn:\"fibt\"(int64 n) -> Pair {\n    $if (n < 2) { $ret Pair { a: n, b: 0 }; }\n    $ret Pair { a: (fibt(n - 1).a + fibt(n - 2).a) % " M ", b: n };\n}\n"
    src = src "$fn:\"sumpad\"(St s) -> int64 {\n    $var: int64 i <- 0;\n    $var: int64 t <- 0;\n    $while (i < " K ") { t <- t + s.pad[i]; i <- i + 1; }\n    $ret t;\n}\n"
    src = src "$fn:\"main\"() -> int64 {\n    $var: St s;\n    s.acc <- 7;\n    s.pad[0] <- 5;\n"
    src = src "    $var: St r <- rec(s, " depth ");\n    put_i64(r.acc); put_sp(); put_i64(r.n); put_sp(); put_i64(sumpad(r)); put_sp(); put_i64(s.n); put_sp(); put_i64(sumpad(s)); put_nl();\n"
    src = src "    $var: St u <- recup(r, " depth ");\n    put_i64(u.acc); put_sp(); put_i64(u.n); put_nl();\n"
    nf = 5 + rnd(500)
    nt = 2 + rnd(15); mn = rnd(20000)
    src = src "    $var: Pair f <- fibp(" nf ");\n    put_i64(f.a); put_sp(); put_i64(f.b); put_nl();\n    put_i64(fibt(" nt ").a); put_nl();\n    $var: Pair mp <- Pair { a: 1, b: 100 };\n    put_i64(isev(mp, " mn ")); put_sp(); put_i64(isod(mp, " mn ")); put_sp(); put_i64(mp.a + mp.b); put_nl();\n    $ret 0;\n}\n"
    # model
    acc = 7; delete pad; for (i = 0; i < K; i++) pad[i] = 0; pad[0] = 5
    for (n = depth; n >= 1; n--) { acc = (acc * 31 + n) % M; pad[n % K] += n }
    ps = 0; for (i = 0; i < K; i++) ps += pad[i]
    ex = acc " " depth " " ps " 0 5\n"
    # the second pass recup(r, depth): recursion unwinds from n = 1 up: t.acc = (t.acc*17 + n) for n = 1..depth, n increments depth times
    for (n = 1; n <= depth; n++) acc = (acc * 17 + n) % M
    ex = ex acc " " (2 * depth) "\n"
    ex = ex fibm(nf) " " fibm(nf + 1) "\n" fibm(nt) "\n"
    ma = 1; mb = 100; for (i = 0; i < mn; i++) { if (i % 2 == 0) mb++; else ma += 2 }
    ev = (mn % 2 == 0) ? ma : mb
    ex = ex ev " "
    ma = 1; mb = 100; for (i = 0; i < mn; i++) { if (i % 2 == 1) mb++; else ma += 2 }
    ex = ex ((mn % 2 == 0) ? mb : ma) " " 101 "\n"
    name = OUT "/recur_" seed
    printf "%s", src > (name ".vtra"); close(name ".vtra")
    ostore(name ".out", ex); close(name ".out")
}
BEGIN { getline_all(PRELUDE); for (n = 0; n < COUNT; n++) one(SEED0 + n) }
