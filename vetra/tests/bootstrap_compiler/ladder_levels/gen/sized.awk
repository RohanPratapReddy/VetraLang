# sized.awk : the generated cases of the category sized (driven by sized.sh). Needs u64.awk and model.awk loaded first.
# Variables: OUT (directory to write), HELPERS (file with the printing helpers).
# For each of the seven types (int8 int16 int32 uint16 uint32 usize isize) and each of twelve operators (+ - * // % & | ^ <&s >&s < ==) one
# program: a table of every pair of boundary operands of the type (the minimum, the maximum, their neighbours, 0, +-1, +-2, patterns, a few
# small values), each pair computed in the program as  r <- a OP b  (comparisons into a bool) and printed as a decimal.
# Expected value: the operator on the 64-bit patterns of the canonical operands with the decisions of the specification (signed
# comparison, //, % and arithmetic >&s exactly for the signed kinds), then the canonical narrowing to the type (typ1.canon). Pairs that
# trap (a zero divisor, the minimum of the 64-bit signed kind divided by -1) are left out. Written from the specification only.
function addv(k, h,   i) { h = m_extend(k, h); if (!m_fits(k, h)) return; for (i = 1; i <= nv; i++) if (V[i] == h) return; V[++nv] = h }
function operands(k,   w, mn, mx, one, h, i) {
    nv = 0; w = m_width(k); mn = m_min(k); mx = m_max(k); one = u_from(1)
    addv(k, mn); addv(k, u_add(mn, one)); addv(k, u_add(mn, u_from(2)))
    addv(k, u_neg(u_from(3))); addv(k, u_neg(u_from(2))); addv(k, u_neg(one))
    addv(k, u_from(0)); addv(k, one); addv(k, u_from(2)); addv(k, u_from(3)); addv(k, u_from(7)); addv(k, u_from(10))
    addv(k, u_sub(mx, u_from(2))); addv(k, u_sub(mx, one)); addv(k, mx)
    addv(k, u_shr(mx, 1)); addv(k, u_add(u_shr(mx, 1), one))
    addv(k, u_shl(one, w - 1)); addv(k, u_shl(one, w / 2)); addv(k, u_sub(u_shl(one, w / 2), one))
    addv(k, "5555555555555555"); addv(k, "aaaaaaaaaaaaaaaa"); addv(k, u_from(100)); addv(k, u_from(63))
    addv(k, u_from(5)); addv(k, u_neg(u_from(10)))
}
function litsrc(k, h,   s) {
    if (h == "8000000000000000") return "0x8000000000000000"
    if (m_signed(k) || h != "" ) { s = u_sdec(h); if (!m_signed(k) && substr(h, 1, 1) ~ /[89a-f]/) return "0x" h; return s }
}
function opname(op) { if (op == "+") return "add"; if (op == "-") return "sub"; if (op == "*") return "mul"; if (op == "//") return "floordiv"; if (op == "%") return "modulo"
    if (op == "&") return "and"; if (op == "|") return "or"; if (op == "^") return "xor"; if (op == "<&s") return "shift_left"; if (op == ">&s") return "shift_right"
    if (op == "<") return "less"; return "equal" }
BEGIN {
    u_init()
    nt = split("int8 int16 int32 uint16 uint32 usize isize", TY, " ")
    no = split("+ - * // % & | ^ <&s >&s < ==", OP, " ")
    total = 0
    for (t = 1; t <= nt; t++) for (o = 1; o <= no; o++) {
        k = m_alias(TY[t]); op = OP[o]; tn = TY[t]
        operands(k)
        name = "operators_" tn "_" opname(op)
        src = OUT "/" name ".vtra"; outf = OUT "/" name ".out"
        printf "" > src; printf "" > outf
        sg = m_signed(k); cmp = (op == "<" || op == "==")
        nchk = 0; nfn = 0; body = ""
        fns = ""
        for (i = 1; i <= nv; i++) for (j = 1; j <= nv; j++) {
            a = V[i]; b = V[j]
            if ((op == "//" || op == "%") && (b == u_from(0) || (sg && m_width(k) == 64 && a == "8000000000000000" && b == "ffffffffffffffff"))) continue
            r = m_op(op, a, b, sg, sg)
            if (!cmp) r = m_extend(k, r)
            body = body "    a <- " litsrc(k, a) "; b <- " litsrc(k, b) ";"
            if (cmp) body = body " c <- a " op " b; put_i64(c); put_nl();\n"
            else body = body " r <- a " op " b; put_i64(r as int64); put_nl();\n"
            print u_sdec(r) >> outf
            nchk++; total++
            if (nchk % 40 == 0) { fns = fns "$fn:\"part" nfn "\"() -> int64 {\n    $var: " tn " a <- 0;\n    $var: " tn " b <- 0;\n    $var: " tn " r <- 0;\n    $var: bool c <- false;\n" body "    $ret 0;\n}\n"; nfn++; body = "" }
        }
        if (body != "") { fns = fns "$fn:\"part" nfn "\"() -> int64 {\n    $var: " tn " a <- 0;\n    $var: " tn " b <- 0;\n    $var: " tn " r <- 0;\n    $var: bool c <- false;\n" body "    $ret 0;\n}\n"; nfn++ }
        printf "%s", fns >> src
        print "$fn:\"main\"() -> int64 {" >> src
        for (f = 0; f < nfn; f++) print "    part" f "();" >> src
        print "    $ret 0;\n}" >> src
        while ((getline l < HELPERS) > 0) print l >> src
        close(HELPERS); close(src); close(outf)
    }
    print "sized.awk: " total " checks" > "/dev/stderr"
}
