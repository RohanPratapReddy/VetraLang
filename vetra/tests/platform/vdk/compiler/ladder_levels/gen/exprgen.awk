# exprgen.awk : random constant expressions of language level 1a with their value and type from the awk model (model.awk, u64.awk).
# Written from docs/.vetra/platform/vdk/compiler/spec/level_one_a_semantics.md (typ1.unary, typ1.binary, typ1.signed, typ1.cast, const.eval); it does not read the
# compiler. Expressions are printed with the minimum of parentheses that the precedence and associativity of the grammar require, so the
# precedence climb of the compiler is exercised too.
# Interface: x_init(seed, allow_suffix, allow_char); x_gen(depth) builds a random tree and returns its root index; x_text(root) is the
# source text; X_VAL[root] the value (16 hex digits), X_KIND[root] the type kind name ("lit", "bool", "int8" ... "uint64"); x_valid is 0
# after x_gen when the tree divides by zero (the caller draws again). x_pool_add(name, kind, value) adds a named constant that leaves
# may refer to.
function x_init(seed, sfx, chr,   i) {
    u_init(); u_seed(seed); X_SFX = sfx; X_CHR = chr; X_N = 0; X_NP = 0
    X_TYPES = "int8 int16 int32 int64 uint8 uint16 uint32 uint64 usize isize"
    X_NTY = split(X_TYPES, X_TY, " ")
    X_NBV = 0
    X_BV[++X_NBV] = "0000000000000000"; X_BV[++X_NBV] = "0000000000000001"; X_BV[++X_NBV] = "0000000000000002"; X_BV[++X_NBV] = "0000000000000003"
    X_BV[++X_NBV] = "000000000000007f"; X_BV[++X_NBV] = "0000000000000080"; X_BV[++X_NBV] = "00000000000000ff"; X_BV[++X_NBV] = "0000000000000100"
    X_BV[++X_NBV] = "0000000000007fff"; X_BV[++X_NBV] = "0000000000008000"; X_BV[++X_NBV] = "000000000000ffff"; X_BV[++X_NBV] = "0000000000010000"
    X_BV[++X_NBV] = "000000007fffffff"; X_BV[++X_NBV] = "0000000080000000"; X_BV[++X_NBV] = "00000000ffffffff"; X_BV[++X_NBV] = "0000000100000000"
    X_BV[++X_NBV] = "7fffffffffffffff"; X_BV[++X_NBV] = "8000000000000000"; X_BV[++X_NBV] = "ffffffffffffffff"; X_BV[++X_NBV] = "000000000000002a"
    X_BV[++X_NBV] = "0000000000000007"; X_BV[++X_NBV] = "000000000000000a"; X_BV[++X_NBV] = "0000000000000040"; X_BV[++X_NBV] = "0000000000000041"
}
function x_rand(n) { return int((U_HV[substr(u_rand(), 16, 1)] * 4096 + U_HV[substr(U_RS, 15, 1)] * 256 + U_HV[substr(U_RS, 14, 1)] * 16 + U_HV[substr(U_RS, 13, 1)]) % n) }
function x_pool_add(name, kind, value) { X_NP++; X_PNAME[X_NP] = name; X_PKIND[X_NP] = kind; X_PVAL[X_NP] = value }
function x_new(kind, val, text, prec) { X_N++; X_KIND[X_N] = kind; X_VAL[X_N] = val; X_TEXT[X_N] = text; X_PREC[X_N] = prec; X_OP[X_N] = ""; X_ENDC[X_N] = 0; return X_N }
# unsigned and signed decimal source spellings of a pattern: a literal has no sign, so a negative value is written as a unary minus by the caller
function x_hexlit(h,   s) { s = h; sub(/^0+/, "", s); if (s == "") s = "0"; return "0x" s }
function x_leaf(   r, k, h, v, t) {
    r = x_rand(100)
    if (r < 12) { v = x_rand(2); return x_new("bool", u_from(v), (v ? "true" : "false"), 99) }
    if (X_NP > 0 && r < 34) { k = 1 + x_rand(X_NP); return x_new(X_PKIND[k], X_PVAL[k], X_PNAME[k], 99) }
    if (X_SFX && r < 50) {                           # a suffixed literal that fits its type
        t = X_TY[1 + x_rand(X_NTY)]; if (t == "usize" || t == "isize") t = (t == "usize") ? "uint64" : "int64"
        h = X_BV[1 + x_rand(X_NBV)]
        if (m_signed(t)) { if (!m_fits(t, h) || substr(h, 1, 1) ~ /[89a-f]/) h = "0000000000000005" }
        else if (!m_fits(t, h)) h = "0000000000000009"
        return x_new(t, h, x_suffixed(h, t), 99)
    }
    if (X_CHR && r < 56) { c = 65 + x_rand(26); return x_new("lit", u_from(c), sprintf("'%c'", c), 99) }
    h = X_BV[1 + x_rand(X_NBV)]
    if (x_rand(3) == 0) return x_new("lit", h, sprintf("%s", u_udec(h)), 99)
    return x_new("lit", h, x_hexlit(h), 99)
}
function x_sfx(t) { if (t == "int8") return "i8"; if (t == "uint8") return "u8"; if (t == "int16") return "i16"; if (t == "uint16") return "u16"; if (t == "int32") return "i32"; if (t == "uint32") return "u32"; if (t == "int64") return "i64"; return "u64" }
function x_suffixed(h, t) { return u_udec(h) x_sfx(t) }
# the result kind of unary - and ~ (typ1.unary)
function x_ukind(k) { if (k == "bool" || k == "uint8" || k == "uint16" || k == "uint32") return "int64"; return k }
function x_aliaskind(k) { if (k == "usize") return "uint64"; if (k == "isize") return "int64"; return k }
function x_unary(op, c,   v, k, n) {
    v = X_VAL[c]; k = X_KIND[c]
    if (op == "-") n = x_new(x_ukind(k), u_neg(v), "-" x_wrap(c, 11), 11)
    if (n) { X_ENDC[n] = (X_PREC[c] < 11) ? 0 : X_ENDC[c]; return n }
    if (op == "~") n = x_new(x_ukind(k), u_not(v), "~" x_wrap(c, 11), 11)
    if (n) { X_ENDC[n] = (X_PREC[c] < 11) ? 0 : X_ENDC[c]; return n }
    n = x_new("bool", u_from(u_iszero(v) ? 1 : 0), "!" x_wrap(c, 11), 11)
    X_ENDC[n] = (X_PREC[c] < 11) ? 0 : X_ENDC[c]; return n
}
# text of the child c as an operand of precedence need: parenthesized when its own precedence is lower; a unary operator after a unary one
# gets a space so that no new token is formed
function x_wrap(c, need,   t) {
    t = X_TEXT[c]
    if (X_PREC[c] < need) return "(" t ")"
    if (need == 11 && X_PREC[c] == 11) return " " t
    return t
}
function x_cast(c, t,   v) {
    v = m_extend(x_aliaskind(t), X_VAL[c])
    c = x_new(x_aliaskind(t), v, x_wrapcast(c) " as " t, 10.5); X_ENDC[c] = 1; return c
}
function x_wrapcast(c) { if (X_PREC[c] < 10.5) return "(" X_TEXT[c] ")"; return X_TEXT[c] }
function x_prec(op) {
    if (op == "||") return 1; if (op == "&&") return 2; if (op == "|") return 3; if (op == "^") return 4; if (op == "&") return 5
    if (op == "==" || op == "!=") return 6; if (op == "<" || op == "<=" || op == ">" || op == ">=") return 7
    if (op == "<&s" || op == ">&s") return 8; if (op == "+" || op == "-") return 9; return 10
}
function x_signedk(k) { return (k == "int8" || k == "int16" || k == "int32" || k == "int64") ? 1 : 0 }
# typ1.binary: the result kind and the decisions; sets X_SG and X_AR for the node being built
function x_binary(op, l, r,   lk, rk, eff, rkind, p, lt, rt, v) {
    lk = X_KIND[l]; rk = X_KIND[r]
    eff = (lk != "lit") ? lk : ((rk == "lit") ? "int64" : rk)
    if (x_prec(op) >= 6 && x_prec(op) <= 7 || op == "&&" || op == "||") rkind = "bool"
    else if (op == "<&s" || op == ">&s") rkind = lk
    else rkind = (lk == "lit" && rk == "lit") ? "lit" : eff
    sg = x_signedk(eff); ar = (x_signedk(lk) || lk == "lit") ? 1 : 0
    v = m_op(op, X_VAL[l], X_VAL[r], sg, ar)
    if (M_TRAP) { X_VALID = 0; v = u_from(0) }
    p = x_prec(op)
    lt = X_TEXT[l]; rt = X_TEXT[r]
    lw = 0; rw = 0
    if (X_PREC[l] < p || (p == 7 && X_PREC[l] == 7) || (op == "<" && X_ENDC[l])) { lt = "(" lt ")"; lw = 1 }
    if (X_PREC[r] <= p) { rt = "(" rt ")"; rw = 1 }
    X_N++; X_KIND[X_N] = rkind; X_VAL[X_N] = v; X_TEXT[X_N] = lt " " op " " rt; X_PREC[X_N] = p; X_ENDC[X_N] = rw ? 0 : X_ENDC[r]
    return X_N
}
function x_gen(depth,   r, c, l, op, ops, n, t) {
    if (depth <= 0 || x_rand(100) < 18 + (3 - depth) * 12) return x_leaf()
    r = x_rand(100)
    if (r < 14) { c = x_gen(depth - 1); n = split("- ~ !", ops, " "); return x_unary(ops[1 + x_rand(n)], c) }
    if (r < 26) { c = x_gen(depth - 1); t = X_TY[1 + x_rand(X_NTY)]; return x_cast(c, t) }
    l = x_gen(depth - 1); c = x_gen(depth - 1)
    n = split("+ - * // % & | ^ <&s >&s == != < <= > >= && ||", ops, " ")
    op = ops[1 + x_rand(n)]
    return x_binary(op, l, c)
}
# x_make(depth) -> the root of a valid random expression (draws again after a division that traps)
function x_make(depth,   root, tries) {
    for (tries = 0; tries < 200; tries++) { X_VALID = 1; root = x_gen(depth); if (X_VALID) return root }
    X_VALID = 1; return x_new("lit", u_from(1), "1", 99)
}
# x_declared(root) -> the name of a type that the value fits (chosen at random among the fitting ones); bool values stay bool
function x_declared(root,   k, list, n, i, t) {
    k = X_KIND[root]
    if (k == "bool" && m_fits("bool", X_VAL[root])) return "bool"
    n = 0
    for (i = 1; i <= X_NTY; i++) if (m_fits(X_TY[i], X_VAL[root])) list[++n] = X_TY[i]
    return list[1 + x_rand(n)]
}
