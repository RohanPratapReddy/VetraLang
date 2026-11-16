# gen.awk : arithmetic differential corpus generator (run through gen.sh). Needs u_sixty_four.awk (exact 64-bit arithmetic).
# Variables: OUT (directory), SEED, NRAND (random pairs per operator), LIBDIR (directory with ../end_to_end/lib/itoa.vt)
# Emits per category:  <name>.vtra  (Vetra-0 program printing one decimal result per line)
#                      <name>.exp   (expected stdout, from the exact 64-bit routines)
#                      <name>.cases (one description per output line, used in failure messages)
function sgn_lit(a) { if (a == "8000000000000000") return "0x8000000000000000"; return u_sdec(a) }
function paren(s) { return (substr(s, 1, 1) == "-") ? "(" s ")" : s }
function uns_lit(a) { return "0x" a }
function lowbits(b,   c1, c2) { c1 = U_HV[substr(b, 15, 1)]; c2 = U_HV[substr(b, 16, 1)]; return (c1 * 16 + c2) % 64 }
function rnd(   r, k, s) {
    r = u_rand(); k = (U_HV[substr(u_rand(), 16, 1)] * 16 + U_HV[substr(u_rand(), 15, 1)]) % 64
    s = u_rand(); if (substr(s, 16, 1) ~ /[0-7]/) return r
    if (substr(s, 16, 1) ~ /[89a-b]/) return u_shr(r, k)
    return u_sar(r, k)
}
function result(op, sg, a, b,   n, z) {
    z = "0000000000000000"
    if (op == "+") return u_sdec(u_add(a, b))
    if (op == "-") return u_sdec(u_sub(a, b))
    if (op == "*") return u_sdec(u_mul(a, b))
    if (op == "//") { u_sfloor(a, b); return u_sdec(U_Q) }
    if (op == "%") { u_sfloor(a, b); return u_sdec(U_R) }
    if (op == "&") return u_sdec(u_and(a, b))
    if (op == "|") return u_sdec(u_or(a, b))
    if (op == "^") return u_sdec(u_xor(a, b))
    if (op == "<&s") return u_sdec(u_shl(a, lowbits(b)))
    if (op == ">&s") return u_sdec((sg == "u") ? u_shr(a, lowbits(b)) : u_sar(a, lowbits(b)))
    if (op == "==") return (a == b) ? 1 : 0
    if (op == "!=") return (a != b) ? 1 : 0
    if (op == "<")  return (sg == "u") ? (u_ult(a, b) ? 1 : 0) : (u_slt(a, b) ? 1 : 0)
    if (op == ">")  return (sg == "u") ? (u_ult(b, a) ? 1 : 0) : (u_slt(b, a) ? 1 : 0)
    if (op == "<=") return (sg == "u") ? (u_ult(b, a) ? 0 : 1) : (u_slt(b, a) ? 0 : 1)
    if (op == ">=") return (sg == "u") ? (u_ult(a, b) ? 0 : 1) : (u_slt(a, b) ? 0 : 1)
    if (op == "&&") return (a != z && b != z) ? 1 : 0
    if (op == "||") return (a != z || b != z) ? 1 : 0
    if (op == "neg") return u_sdec(u_neg(a))
    if (op == "not") return u_sdec(u_not(a))
    if (op == "lnot") return (a == z) ? 1 : 0
    print "gen.awk: bad op " op > "/dev/stderr"; exit 1
}
# begin a category file set
function begin(name, sg,   t) { cur = name; csg = sg; nc = 0; fcnt = 0; incase = 0; body = ""; fnbodies = ""; expf = OUT "/" name ".exp"; casef = OUT "/" name ".cases"; printf "" > expf; printf "" > casef
    ty = (sg == "u") ? "uint64" : "int64" }
function flushfn() { if (incase) { fns = fns "$fn:\"t" fcnt "\"() -> int64 {\n    $var: " ty " a <- 0;\n    $var: " ty " b <- 0;\n" body "    $ret 0;\n}\n"; fcnt++; body = ""; incase = 0 } }
function addcase(op, a, b, desc,   lit, opstr, res, expr) {
    res = result(op, csg, a, b)
    if (op == "neg") expr = "-a"; else if (op == "not") expr = "~a"; else if (op == "lnot") expr = "!a"; else expr = "a " op " b"
    body = body "    a <- " ((csg == "u") ? uns_lit(a) : sgn_lit(a)) ";"
    if (!(op == "neg" || op == "not" || op == "lnot")) body = body " b <- " ((csg == "u") ? uns_lit(b) : sgn_lit(b)) ";"
    body = body " put_i64(" expr "); put_nl();\n"
    print res >> expf; print desc >> casef
    nc++; incase++
    if (csg == "s" && nc % 4 == 0) {   # literal form (signed programs only: literals have no declared signedness)
        if (op == "neg") expr = "-(" paren(sgn_lit(a)) ")"; else if (op == "not") expr = "~(" paren(sgn_lit(a)) ")"; else if (op == "lnot") expr = "!(" paren(sgn_lit(a)) ")"
        else expr = paren(sgn_lit(a)) " " op " " paren(sgn_lit(b))
        body = body "    put_i64(" expr "); put_nl();\n"
        print res >> expf; print desc " [literal form]" >> casef
    }
    if (incase >= 40) flushfn()
}
function finish(   k, m) { flushfn()
    m = OUT "/" cur ".vtra"
    while ((getline l < (LIBDIR "/itoa.vt")) > 0) print l > m
    close(LIBDIR "/itoa.vt")
    printf "%s", fns >> m
    print "$fn:\"main\"(int64 argc, ptr argv) -> int64 {" >> m
    for (k = 0; k < fcnt; k++) print "    t" k "();" >> m
    print "    $ret 0;\n}" >> m
    close(m); close(expf); close(casef); fns = ""; ncat++; total += nc * ((csg == "s") ? 1.25 : 1) }
function addbound(h) { BV[++nb] = h }
BEGIN {
    u_init(); u_seed(SEED); nb = 0
    z = "0000000000000000"; one = u_from(1)
    addbound(z); addbound(one); addbound(u_neg(one)); addbound(u_from(2)); addbound(u_neg(u_from(2)))
    addbound("8000000000000000"); addbound("7fffffffffffffff"); addbound("8000000000000001")   # MIN, MAX, -(2^63-1)
    addbound("0000000100000000"); addbound("ffffffff00000000")                                    # +-2^32
    addbound(u_from(3)); addbound(u_neg(u_from(3))); addbound(u_from(10)); addbound(u_neg(u_from(10)))
    addbound("00000000ffffffff"); addbound("0000000080000000"); addbound("ffffffff80000000")
    for (k = 0; k < 64; k += 3) { addbound(u_shl(one, k)); }                                       # powers of two
    addbound(u_neg(u_shl(one, 40))); addbound(u_neg(u_shl(one, 62))); addbound(u_add(u_shl(one, 62), one))
    addbound(u_from(255)); addbound(u_from(256)); addbound("ffffffffffffff00")
    # shift counts
    ns = split("0 1 2 3 7 8 15 16 31 32 33 47 62 63 64 65 66 100 127 128 129 255 256 1000", SCN, " ")
    split("+ - * & | ^ == != < <= > >= && ||", BOPS, " ")
    nops = 14
    for (oi = 1; oi <= nops; oi++) {                       # signed binary operators
        op = BOPS[oi]; nm = "s_" ((op == "+") ? "add" : (op == "-") ? "sub" : (op == "*") ? "mul" : (op == "&") ? "and" : (op == "|") ? "or" : (op == "^") ? "xor" : (op == "==") ? "eq" : (op == "!=") ? "ne" : (op == "<") ? "lt" : (op == "<=") ? "le" : (op == ">") ? "gt" : (op == ">=") ? "ge" : (op == "&&") ? "land" : "lor")
        begin(nm, "s")
        for (i = 1; i <= nb; i++) for (j = 1; j <= nb; j++) addcase(op, BV[i], BV[j], sgn_lit(BV[i]) " " op " " sgn_lit(BV[j]))
        for (r = 0; r < NRAND; r++) { a = rnd(); b = (r % 5 == 0) ? a : rnd(); addcase(op, a, b, sgn_lit(a) " " op " " sgn_lit(b)) }
        finish()
    }
    begin("s_floordiv", "s")                               # // and % (b != 0, not (MIN,-1))
    for (i = 1; i <= nb; i++) for (j = 1; j <= nb; j++) {
        if (u_iszero(BV[j])) continue
        if (BV[i] == "8000000000000000" && BV[j] == "ffffffffffffffff") continue
        addcase("//", BV[i], BV[j], sgn_lit(BV[i]) " // " sgn_lit(BV[j]))
    }
    for (r = 0; r < NRAND; r++) { a = rnd(); b = rnd(); if (u_iszero(b) || (a == "8000000000000000" && b == "ffffffffffffffff")) continue; addcase("//", a, b, sgn_lit(a) " // " sgn_lit(b)) }
    finish()
    begin("s_floormod", "s")
    for (i = 1; i <= nb; i++) for (j = 1; j <= nb; j++) {
        if (u_iszero(BV[j])) continue
        if (BV[i] == "8000000000000000" && BV[j] == "ffffffffffffffff") continue
        addcase("%", BV[i], BV[j], sgn_lit(BV[i]) " % " sgn_lit(BV[j]))
    }
    for (r = 0; r < NRAND; r++) { a = rnd(); b = rnd(); if (u_iszero(b) || (a == "8000000000000000" && b == "ffffffffffffffff")) continue; addcase("%", a, b, sgn_lit(a) " % " sgn_lit(b)) }
    finish()
    begin("s_shl", "s")                                    # shifts: counts are masked to 6 bits
    for (i = 1; i <= nb; i++) for (j = 1; j <= ns; j++) addcase("<&s", BV[i], u_from(SCN[j]), sgn_lit(BV[i]) " <&s " SCN[j])
    for (j = 1; j <= nb; j++) addcase("<&s", u_from(1), BV[j], "1 <&s " sgn_lit(BV[j]))
    for (r = 0; r < NRAND; r++) { a = rnd(); b = rnd(); addcase("<&s", a, b, sgn_lit(a) " <&s " sgn_lit(b)) }
    finish()
    begin("s_sar", "s")                                    # >&s on int64 = arithmetic
    for (i = 1; i <= nb; i++) for (j = 1; j <= ns; j++) addcase(">&s", BV[i], u_from(SCN[j]), sgn_lit(BV[i]) " >&s " SCN[j])
    for (j = 1; j <= nb; j++) addcase(">&s", "8000000000000000", BV[j], "MIN >&s " sgn_lit(BV[j]))
    for (r = 0; r < NRAND; r++) { a = rnd(); b = rnd(); addcase(">&s", a, b, sgn_lit(a) " >&s " sgn_lit(b)) }
    finish()
    begin("u_shr", "u")                                    # >&s on uint64 = logical
    for (i = 1; i <= nb; i++) for (j = 1; j <= ns; j++) addcase(">&s", BV[i], u_from(SCN[j]), "u" uns_lit(BV[i]) " >&s " SCN[j])
    for (j = 1; j <= nb; j++) addcase(">&s", "8000000000000000", BV[j], "u0x8000000000000000 >&s " sgn_lit(BV[j]))
    for (r = 0; r < NRAND; r++) { a = rnd(); b = rnd(); addcase(">&s", a, b, "u" uns_lit(a) " >&s " uns_lit(b)) }
    finish()
    begin("u_shl", "u")
    for (i = 1; i <= nb; i++) for (j = 1; j <= ns; j++) addcase("<&s", BV[i], u_from(SCN[j]), "u" uns_lit(BV[i]) " <&s " SCN[j])
    finish()
    split("== != < <= > >=", UOPS, " ")
    for (oi = 1; oi <= 6; oi++) {                          # unsigned comparisons
        op = UOPS[oi]; nm = "u_" ((op == "==") ? "eq" : (op == "!=") ? "ne" : (op == "<") ? "lt" : (op == "<=") ? "le" : (op == ">") ? "gt" : "ge")
        begin(nm, "u")
        for (i = 1; i <= nb; i++) for (j = 1; j <= nb; j++) addcase(op, BV[i], BV[j], "u" uns_lit(BV[i]) " " op " u" uns_lit(BV[j]))
        for (r = 0; r < NRAND; r++) { a = rnd(); b = (r % 5 == 0) ? a : rnd(); addcase(op, a, b, "u" uns_lit(a) " " op " u" uns_lit(b)) }
        finish()
    }
    split("neg not lnot", UN, " ")
    begin("s_unary", "s")
    for (oi = 1; oi <= 3; oi++) {
        for (i = 1; i <= nb; i++) addcase(UN[oi], BV[i], z, UN[oi] " " sgn_lit(BV[i]))
        for (r = 0; r < NRAND; r++) { a = rnd(); addcase(UN[oi], a, z, UN[oi] " " sgn_lit(a)) }
    }
    finish()
    # bitwise ops on unsigned variables as well (same bit patterns, different declared type)
    split("& | ^", XOPS, " ")
    for (oi = 1; oi <= 3; oi++) {
        op = XOPS[oi]; begin("u_" ((op == "&") ? "and" : (op == "|") ? "or" : "xor"), "u")
        for (r = 0; r < NRAND; r++) { a = rnd(); b = rnd(); addcase(op, a, b, "u" uns_lit(a) " " op " u" uns_lit(b)) }
        finish()
    }
    print "categories=" ncat > "/dev/stderr"
}
