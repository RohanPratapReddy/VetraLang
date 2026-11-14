# sized_unit.awk : writes the command file and the expected output of probes/sized_probe.vtra from the awk model (model.awk).
# Variables: IN (command file to write), WANT (expected output to write), CONSTS (constants.tbl, only for the token kind numbers).
# Needs u64.awk and model.awk loaded first.
function hex(n,   h) { return u_from(n) }
function emit(cmdline, want) { print cmdline > IN; print want > WANT }
function tok(name) { return TOKV[name] }
BEGIN {
    u_init()
    while ((getline line < CONSTS) > 0) { split(line, f, " "); if (f[1] ~ /^(TK_OP_[A-Z]+|TY_[A-Z0-9]+|SFX_[A-Z0-9]+)$/ && f[2] ~ /^[0-9]+$/) TOKV[f[1]] = f[2] + 0 }
    close(CONSTS)
    # kinds in the order of the numbers of TY_*: name, number
    nk = 0
    K[++nk] = "int64"; KN["int64"] = TOKV["TY_INT64"]; K[++nk] = "uint64"; KN["uint64"] = TOKV["TY_UINT64"]
    K[++nk] = "uint8"; KN["uint8"] = TOKV["TY_UINT8"]; K[++nk] = "bool"; KN["bool"] = TOKV["TY_BOOL"]
    K[++nk] = "int8"; KN["int8"] = TOKV["TY_INT8"]; K[++nk] = "int16"; KN["int16"] = TOKV["TY_INT16"]
    K[++nk] = "int32"; KN["int32"] = TOKV["TY_INT32"]; K[++nk] = "uint16"; KN["uint16"] = TOKV["TY_UINT16"]
    K[++nk] = "uint32"; KN["uint32"] = TOKV["TY_UINT32"]
    z = u_from(0); one = u_from(1)
    # patterns for fits / extend
    np = 0
    P[++np] = z; P[++np] = one; P[++np] = u_neg(one); P[++np] = u_from(2); P[++np] = u_from(127); P[++np] = u_from(128); P[++np] = u_from(255); P[++np] = u_from(256)
    P[++np] = u_neg(u_from(128)); P[++np] = u_neg(u_from(129)); P[++np] = u_from(32767); P[++np] = u_from(32768); P[++np] = u_from(65535); P[++np] = u_from(65536)
    P[++np] = u_neg(u_from(32768)); P[++np] = u_neg(u_from(32769)); P[++np] = u_from(2147483647); P[++np] = u_from(2147483648); P[++np] = u_from(4294967295); P[++np] = u_from(4294967296)
    P[++np] = u_neg(u_from(2147483648)); P[++np] = u_neg(u_from(2147483649)); P[++np] = "7fffffffffffffff"; P[++np] = "8000000000000000"; P[++np] = "8000000000000001"
    P[++np] = "0123456789abcdef"; P[++np] = "fedcba9876543210"; P[++np] = u_from(300); P[++np] = u_from(44)
    for (i = 1; i <= nk; i++) for (j = 1; j <= np; j++) {
        k = K[i]; e = m_extend(k, P[j])
        emit("1 " u_h16(KN[k]) " " P[j], u_from(m_fits(k, P[j])) " " e " ")
    }
    # arithmetic with decisions
    nv = 0
    V[++nv] = z; V[++nv] = one; V[++nv] = u_from(2); V[++nv] = u_from(3); V[++nv] = u_from(7); V[++nv] = u_from(63); V[++nv] = u_from(64); V[++nv] = u_from(65)
    V[++nv] = u_from(255); V[++nv] = u_from(256); V[++nv] = u_neg(one); V[++nv] = u_neg(u_from(2)); V[++nv] = u_neg(u_from(128)); V[++nv] = u_neg(u_from(1000))
    V[++nv] = "7fffffffffffffff"; V[++nv] = "8000000000000000"; V[++nv] = "ffffffff00000000"; V[++nv] = "00000000ffffffff"; V[++nv] = "0123456789abcdef"; V[++nv] = "fedcba9876543210"
    nops = split("+ - * & | ^ <&s >&s // % == != < <= > >= && ||", OPS, " ")
    for (o = 1; o <= nops; o++) for (sg = 0; sg <= 1; sg++) for (ar = 0; ar <= 1; ar++) for (i = 1; i <= nv; i++) for (j = 1; j <= nv; j++) {
        op = OPS[o]
        if (op != ">&s" && ar) continue
        if ((op == "+" || op == "-" || op == "*" || op == "&" || op == "|" || op == "^" || op == "<&s" || op == "==" || op == "!=" || op == "&&" || op == "||") && sg) continue
        if (op == "<&s" && ar) continue
        key = "TK_OP_" ; 
        n = tokname(op)
        r = m_op(op, V[i], V[j], sg, ar)
        emit("2 " u_h16(TOKV[n]) " " V[i] " " V[j] " " u_h16(sg) " " u_h16(ar), r " " u_from(M_TRAP) " ")
    }
    # conversion and cast rules for every pair of kinds (the ten kinds plus ptr, struct, lit; void)
    nn = 0
    N[++nn] = "int64"; N[++nn] = "uint64"; N[++nn] = "uint8"; N[++nn] = "bool"; N[++nn] = "int8"; N[++nn] = "int16"; N[++nn] = "int32"; N[++nn] = "uint16"; N[++nn] = "uint32"
    N[++nn] = "ptr"; N[++nn] = "struct"; N[++nn] = "lit"; N[++nn] = "void"
    KN["ptr"] = 5; KN["struct"] = 7; KN["lit"] = 8; KN["void"] = 6
    for (i = 1; i <= nn; i++) for (j = 1; j <= nn; j++) {
        d = N[i]; s = N[j]
        emit("3 " u_h16(KN[d]) " " u_h16(KN[s]), u_from(conv(d, s)) " " u_from(cast(d, s)) " ")
    }
    # unary kinds
    for (i = 1; i <= nn; i++) {
        k = N[i]; r = -1
        if (k == "int8" || k == "int16" || k == "int32") r = KN[k]
        if (k == "uint16" || k == "uint32") r = KN["int64"]
        emit("4 " u_h16(TOKV["TK_OP_MINUS"]) " " u_h16(KN[k]), (r < 0) ? "ffffffffffffffff " : u_from(r) " ")
        emit("4 " u_h16(TOKV["TK_OP_TILDE"]) " " u_h16(KN[k]), (r < 0) ? "ffffffffffffffff " : u_from(r) " ")
    }
    # suffix types
    split("0:lit 1:uint8 2:int8 3:uint16 4:int16 5:uint32 6:int32 7:uint64 8:int64 9:uint64 10:int64", SX, " ")
    for (i = 1; i <= 11; i++) { split(SX[i], q, ":"); emit("5 " u_h16(q[1]), u_from(KN[q[2]]) " ") }
    # kind properties
    for (i = 1; i <= nn; i++) {
        k = N[i]; isi = (k == "bool" || k == "ptr" || k == "struct" || k == "lit" || k == "void") ? 0 : 1
        w = (k == "ptr" || k == "struct" || k == "lit" || k == "void") ? 64 : m_width(k)
        sgn = (k ~ /^int/) ? 1 : 0
        sized = (k == "int8" || k == "int16" || k == "int32" || k == "uint16" || k == "uint32") ? 1 : 0
        emit("6 " u_h16(KN[k]), u_from(w) " " u_from(sgn) " " u_from(isi) " " u_from(sized) " " u_from(isi || k == "bool") " ")
    }
    close(IN); close(WANT)
}
function tokname(op) {
    if (op == "+") return "TK_OP_PLUS"; if (op == "-") return "TK_OP_MINUS"; if (op == "*") return "TK_OP_STAR"; if (op == "//") return "TK_OP_FLOORDIV"
    if (op == "%") return "TK_OP_PERCENT"; if (op == "&") return "TK_OP_AMP"; if (op == "|") return "TK_OP_PIPE"; if (op == "^") return "TK_OP_CARET"
    if (op == "<&s") return "TK_OP_SHL"; if (op == ">&s") return "TK_OP_SHR"; if (op == "==") return "TK_OP_EQ"; if (op == "!=") return "TK_OP_NE"
    if (op == "<") return "TK_OP_LT"; if (op == "<=") return "TK_OP_LE"; if (op == ">") return "TK_OP_GT"; if (op == ">=") return "TK_OP_GE"
    if (op == "&&") return "TK_OP_ANDAND"; if (op == "||") return "TK_OP_OROR"
}
# the conversion rule of typ1.convert for a store of kind s into kind d (literal sources excluded: lit is the flexible kind; here lit = 0)
function isint(k) { return (k == "int8" || k == "int16" || k == "int32" || k == "int64" || k == "uint8" || k == "uint16" || k == "uint32" || k == "uint64") }
function base(k) { return (k == "int64" || k == "uint64" || k == "uint8" || k == "bool" || k == "ptr" || k == "struct") }
function conv(d, s) {
    if (d == s) return 1
    if (isint(d) && isint(s) && m_signed(d) == m_signed(s) && m_width(s) <= m_width(d)) return 1
    if (base(d) && base(s)) return 1
    if (s == "bool" && isint(d)) return 1
    return 0
}
function cast(d, s) {
    if (!(isint(d) || d == "ptr" || d == "struct")) return 0
    return (isint(s) || s == "bool" || s == "ptr" || s == "struct" || s == "lit") ? 1 : 0
}
