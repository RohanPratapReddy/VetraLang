# derivative_segments.awk : appends four columns to derivatives-unified.csv (POSIX-style awk, tested with gawk).
#   vetra_segments            bracketed list of equivalent Vetra code segments of the row's expression
#   vetra_derivative_segment  derivative segment, starts with a method tag (#exact, #approx, #lookup, #numeric)
#   vbf_hex_segments          bracketed list aligned with vetra_segments: VBF module hex of each form, or none
#   vbf_hex_derivative        VBF module hex of the derivative segment, or none
# Usage: awk -f derivative_segments.awk [-v hexcache=FILE] [-v stats=FILE] derivatives-unified.csv > out.csv
# hexcache: lines "hex<TAB>segment text" produced by a converter run; a segment that is not listed gets none (never guessed).
# The original 40 columns are copied byte for byte.
BEGIN {
    BADV = "BAD"
    defn()
    if (hexcache != "") { while ((getline ln < hexcache) > 0) { t = index(ln, "\t"); if (t > 1) HEX[substr(ln, t + 1)] = substr(ln, 1, t - 1) } close(hexcache) }
    nrow = 0
}
# ---------------------------------------------------------------- function table
# line: aliases ; arity ; stdname ; expansion (A, B placeholders) ; doc name
function deff(aliases, ar, std, expn, doc,    n, i, a) {
    n = split(aliases, a, ",")
    for (i = 1; i <= n; i++) { ALIAS[a[i]] = a[1] }
    FAR[a[1]] = ar; FSTD[a[1]] = std; FEXP[a[1]] = expn; FDOC[a[1]] = (doc == "" ? a[1] : doc)
}
function defn() {
    deff("exp", 1, "num_exp", "", "exp")
    deff("log,ln", 1, "num_log", "", "ln")
    deff("sin", 1, "num_sin", "", "sin"); deff("cos", 1, "num_cos", "", "cos"); deff("tan", 1, "num_tan", "", "tan")
    deff("asin,arcsin", 1, "num_asin", "", "asin"); deff("acos,arccos", 1, "num_acos", "", "acos"); deff("atan,arctan", 1, "num_atan", "", "atan")
    deff("sinh", 1, "num_sinh", "", "sinh"); deff("cosh", 1, "num_cosh", "", "cosh"); deff("tanh", 1, "num_tanh", "", "tanh")
    deff("asinh,arsinh,arcsinh", 1, "", "num_log(A + sqrt(A * A + 1))", "asinh")
    deff("acosh,arcosh,arccosh", 1, "", "num_log(A + sqrt(A * A - 1))", "acosh")
    deff("atanh,artanh,arctanh", 1, "", "0.5 * num_log((1 + A) / (1 - A))", "atanh")
    deff("cot", 1, "", "1 / num_tan(A)", "cot"); deff("sec", 1, "", "1 / num_cos(A)", "sec"); deff("csc", 1, "", "1 / num_sin(A)", "csc")
    deff("sqrt", 1, "sqrt", "", "sqrt"); deff("cbrt", 1, "num_cbrt", "", "cbrt"); deff("abs,fabs", 1, "fabs", "", "abs")
    deff("sign,sgn", 1, "", "", "sign")
    deff("erf", 1, "num_erf", "", "erf"); deff("erfc", 1, "num_erfc", "", "erfc")
    deff("Gamma,gamma", 1, "num_tgamma", "", "Gamma"); deff("lgamma,loggamma", 1, "num_lgamma", "", "lgamma")
    deff("psi,digamma", 1, "", "", "digamma"); deff("zeta", 1, "num_riemann_zeta", "", "zeta")
    deff("sigmoid,expit", 1, "lay_sigmoid", "1 / (1 + e**(-A))", "sigmoid")
    deff("relu", 1, "lay_relu", "num_fmax(0, A)", "relu")
    deff("softplus", 1, "lay_softplus", "num_log(1 + e**(A))", "softplus")
    deff("silu,swish", 1, "", "A / (1 + e**(-A))", "silu")
    deff("gelu", 1, "", "0.5 * A * (1 + num_erf(A / sqrt(2)))", "gelu")
    deff("softsign", 1, "", "A / (1 + fabs(A))", "softsign")
    deff("log2", 1, "", "num_log(A) / num_log(2)", "log2"); deff("log10", 1, "", "num_log(A) / num_log(10)", "log10")
    deff("log1p", 1, "", "num_log(1 + A)", "log1p"); deff("expm1", 1, "", "e**(A) - 1", "expm1")
    deff("max", 2, "num_fmax", "", "max"); deff("min", 2, "num_fmin", "", "min")
    deff("atan2", 2, "num_atan_two", "", "atan2"); deff("hypot", 2, "num_hypot", "", "hypot"); deff("pow", 2, "num_pow", "", "pow")
    # abstract function parameters
    n = split("f g h u v F G w", ab, " "); for (i = 1; i <= n; i++) ABS[ab[i]] = 1
    # approximation forms of a root call, argument placeholder A
    AP["exp"] = "1 + A + A**2 / 2 + A**3 / 6 + A**4 / 24 + A**5 / 120|(1 + A / 64)**64"
    AP["sin"] = "A - A**3 / 6 + A**5 / 120 - A**7 / 5040"
    AP["cos"] = "1 - A**2 / 2 + A**4 / 24 - A**6 / 720"
    AP["tan"] = "num_sin(A) / num_cos(A)|A + A**3 / 3 + 2 * A**5 / 15"
    AP["sinh"] = "(e**(A) - e**(-A)) / 2|A + A**3 / 6 + A**5 / 120"
    AP["cosh"] = "(e**(A) + e**(-A)) / 2|1 + A**2 / 2 + A**4 / 24"
    AP["tanh"] = "(e**(2 * A) - 1) / (e**(2 * A) + 1)|A * (15 + A**2) / (15 + 6 * A**2)|1 - 2 / (e**(2 * A) + 1)"
    AP["atan"] = "A - A**3 / 3 + A**5 / 5 - A**7 / 7"
    AP["asin"] = "A + A**3 / 6 + 3 * A**5 / 40"
    AP["erf"] = "2 / sqrt(pi) * (A - A**3 / 3 + A**5 / 10 - A**7 / 42)"
    AP["sigmoid"] = "0.5 + 0.5 * num_tanh(0.5 * A)|0.5 + A / 4 - A**3 / 48 + A**5 / 480"
    AP["softplus"] = "num_fmax(A, 0) + num_log(1 + e**(-fabs(A)))|num_log(2) + A / 2 + A**2 / 8 - A**4 / 192"
    AP["relu"] = "(A + fabs(A)) / 2"
    AP["sqrt"] = "A**0.5|num_pow(A, 0.5)"
    AP["log"] = "2 * ((A - 1) / (A + 1) + ((A - 1) / (A + 1))**3 / 3 + ((A - 1) / (A + 1))**5 / 5)"
    AP["abs"] = "sqrt(A * A)|num_hypot(A, 0)"
    AP["expm1"] = "A + A**2 / 2 + A**6 / 720 + A**3 / 6 + A**4 / 24 + A**5 / 120"
    AP["log1p"] = "A - A**2 / 2 + A**3 / 3 - A**4 / 4"
    # derivative approximations of a root call applied to the bare variable
    DA["exp"] = "1 + x + x**2 / 2 + x**3 / 6 + x**4 / 24"
    DA["sin"] = "1 - x**2 / 2 + x**4 / 24 - x**6 / 720"
    DA["cos"] = "-x + x**3 / 6 - x**5 / 120"
    DA["sinh"] = "1 + x**2 / 2 + x**4 / 24"
    DA["cosh"] = "x + x**3 / 6 + x**5 / 120"
    DA["atan"] = "1 - x**2 + x**4 - x**6"
    DA["tanh"] = "1 - x**2 + 2 * x**4 / 3"
    DA["sigmoid"] = "0.25 - x**2 / 16 + x**4 / 96"
    DA["erf"] = "2 / sqrt(pi) * (1 - x**2 + x**4 / 2 - x**6 / 6)"
    DA["log1p"] = "1 - x + x**2 - x**3"
    PIV = 3.141592653589793; EV = 2.718281828459045
    LAN[0] = 0.99999999999980993; LAN[1] = 676.5203681218851; LAN[2] = -1259.1392167224028; LAN[3] = 771.32342877765313
    LAN[4] = -176.61502916214059; LAN[5] = 12.507343278686905; LAN[6] = -0.13857109526572012; LAN[7] = 9.9843695780195716e-6; LAN[8] = 1.5056327351493116e-7
}
# ---------------------------------------------------------------- tokenizer and parser
function tokenize(s,    i, c, n, j, w, d) {
    nt = 0; i = 1; n = length(s); perr = ""
    while (i <= n) {
        c = substr(s, i, 1)
        if (c == " ") { i++; continue }
        if (c ~ /[0-9]/ || (c == "." && substr(s, i + 1, 1) ~ /[0-9]/)) {
            j = i; while (j <= n && substr(s, j, 1) ~ /[0-9.]/) j++
            if (substr(s, j, 1) ~ /[A-Za-z_]/ && substr(s, j, 1) !~ /[xyzntsuvwabcdefghijklmopqrXYZ]/) { perr = "num"; return 0 }
            w = substr(s, i, j - i); if (w ~ /\..*\./) { perr = "num"; return 0 }
            nt++; TK[nt] = w; TT[nt] = "n"; i = j; continue
        }
        if (c ~ /[A-Za-z_]/) {
            j = i; while (j <= n && substr(s, j, 1) ~ /[A-Za-z0-9_]/) j++
            w = substr(s, i, j - i)
            d = 0; while (substr(s, j, 1) == "'") { d++; j++ }
            nt++; TK[nt] = w; TT[nt] = "i"; TP[nt] = d; i = j; continue
        }
        if (c == "*" && substr(s, i + 1, 1) == "*") { nt++; TK[nt] = "**"; TT[nt] = "o"; i += 2; continue }
        if (c == "^") { nt++; TK[nt] = "**"; TT[nt] = "o"; i++; continue }
        if (c ~ /[-+*\/(),]/) { nt++; TK[nt] = c; TT[nt] = "o"; i++; continue }
        if (c == "|") { nt++; TK[nt] = "|"; TT[nt] = "o"; i++; continue }
        perr = "chr"; return 0
    }
    return 1
}
function newn(t, v, l, r) { nn++; NT_[nn] = t; NV[nn] = v; NL[nn] = l; NRt[nn] = r; return nn }
function peek() { return (pp <= nt ? TK[pp] : "") }
function ptype() { return (pp <= nt ? TT[pp] : "") }
function isvarname(w) { return (w ~ /^[A-Za-z]$/ || w ~ /^[A-Za-z][0-9]$/ || w ~ /^[A-Za-z]_[a-z0-9]$/ || w ~ /^(alpha|beta|theta|phi|lambda|mu|nu|rho|sigma|tau|omega|delta|eta|kappa|epsilon)$/) }
function pexpr(    l, op, r) {
    l = pterm()
    while (!perr && (peek() == "+" || peek() == "-") && ptype() == "o") { op = peek(); pp++; r = pterm(); l = newn("b", op, l, r) }
    return l
}
function startsatom() { return (pp <= nt && (TT[pp] == "n" || TT[pp] == "i" || TK[pp] == "(")) }
function pterm(    l, op, r) {
    l = punary()
    while (!perr) {
        if (ptype() == "o" && (peek() == "*" || peek() == "/")) { op = peek(); pp++; r = punary(); l = newn("b", op, l, r) }
        else if (startsatom()) { r = punary(); l = newn("b", "*", l, r) }
        else break
    }
    return l
}
function punary(    r) {
    if (ptype() == "o" && peek() == "-") { pp++; r = punary(); return newn("u", "-", r, 0) }
    if (ptype() == "o" && peek() == "+") { pp++; return punary() }
    return ppow()
}
function ppow(    b, e) {
    b = patom()
    if (!perr && ptype() == "o" && peek() == "**") { pp++; e = punary(); return newn("b", "**", b, e) }
    return b
}
function patom(    w, a1, a2, c, k, p, nm) {
    if (pp > nt) { perr = "eof"; return 0 }
    if (ptype() == "n") { w = peek(); pp++; return newn("n", w, 0, 0) }
    if (peek() == "(" && ptype() == "o") {
        pp++; a1 = pexpr(); if (peek() != ")") { perr = "paren"; return 0 } pp++; return a1
    }
    if (peek() == "|" && ptype() == "o") {
        pp++; a1 = pexpr(); if (peek() != "|") { perr = "bar"; return 0 } pp++; return newn("f", "abs", a1, 0)
    }
    if (ptype() != "i") { perr = "tok"; return 0 }
    w = peek(); p = TP[pp]; pp++
    if (peek() == "(" && ptype() == "o") {
        pp++
        a1 = pexpr(); a2 = 0
        if (peek() == ",") { pp++; a2 = pexpr() }
        if (peek() != ")") { perr = "call"; return 0 } pp++
        if (p == 0 && (w in ALIAS)) {
            c = ALIAS[w]
            if (FAR[c] == 1 && a2 != 0) { perr = "arity"; return 0 }
            if (FAR[c] == 2 && a2 == 0) { perr = "arity"; return 0 }
            return newn("f", c, a1, a2)
        }
        if (w in ABS && a2 == 0) {   # abstract function f, f', f''
            nm = (p == 0 ? w : (p == 1 ? "d" w : "dd" w)); ABSUSED[nm] = 1
            return newn("a", nm, a1, 0)
        }
        perr = "func"; return 0
    }
    if (p > 0) { perr = "prime"; return 0 }
    if (w == "pi") return newn("k", "pi", 0, 0)
    if (w == "e") return newn("k", "e", 0, 0)
    if (isvarname(w)) { if (!(w in VARSEEN)) { VARSEEN[w] = 1; nv++; VARL[nv] = w } return newn("v", w, 0, 0) }
    perr = "ident"; return 0
}
# parse string s; returns root node or 0
function parse(s,    r) {
    delete VARSEEN; nv = 0; delete ABSUSED
    if (!tokenize(s)) return 0
    if (nt == 0) return 0
    pp = 1; r = pexpr()
    if (perr || pp <= nt) return 0
    return r
}
# ---------------------------------------------------------------- printing
# mode 0 std names, 1 doc names, 2 operator forms, 3 fully expanded
function prec(n) {
    if (NT_[n] == "b") { if (NV[n] == "+" || NV[n] == "-") return 1; if (NV[n] == "*" || NV[n] == "/") return 2; return 4 }
    if (NT_[n] == "u") return 3
    return 9
}
function wrap(n, need, md,    s) { s = pr(n, md); if (prec(n) < need && !(n in HOIST) && unparen(s) == s) return "(" s ")"; return s }
function numstr(v) { return v }
function callstr(c, A, B, md,    t) {
    if (md == 1) return FDOC[c] "(" A (B != "" ? ", " B : "") ")"
    if (md == 3 && FEXP[c] != "") return expwrap(expand(FEXP[c], A, B))
    if (md == 2) {
        if (c == "exp") return "e**(" A ")"
        if (c == "sqrt") return "(" A ")**0.5"
        if (c == "cbrt") return "(" A ")**(1 / 3)"
        if (FEXP[c] != "" && FSTD[c] == "") return expwrap(expand(FEXP[c], A, B))
    }
    if (FSTD[c] != "") return FSTD[c] "(" A (B != "" ? ", " B : "") ")"
    if (FEXP[c] != "" && md != 1) return expwrap(expand(FEXP[c], A, B))
    return FDOC[c] "(" A (B != "" ? ", " B : "") ")"
}
function expwrap(t,    i, d, c, n) {   # parenthesise an expansion unless it is a single call
    if (t ~ /^[A-Za-z_0-9]+\(/ && substr(t, length(t)) == ")") {
        d = 0; n = length(t)
        for (i = 1; i <= n; i++) { c = substr(t, i, 1); if (c == "(") d++; else if (c == ")") { d--; if (d == 0 && i < n) return "(" t ")" } }
        return t
    }
    return "(" t ")"
}
function expand(t, A, B,    out, i, ch, pa, pb) {
    t = fl(t)
    pa = (A ~ /^[A-Za-z0-9_.]+$/ || A ~ /^[A-Za-z0-9_]+\([^()]*\)$/ ? A : "(" A ")"); pb = (B ~ /^[A-Za-z0-9_.]+$/ || B ~ /^[A-Za-z0-9_]+\([^()]*\)$/ ? B : "(" B ")")
    out = ""
    for (i = 1; i <= length(t); i++) {
        ch = substr(t, i, 1)
        if (ch == "A" && (i > 1 ? substr(t, i - 1, 1) : "") !~ /[A-Za-z_]/ && substr(t, i + 1, 1) !~ /[A-Za-z_]/) out = out pa
        else if (ch == "B" && (i > 1 ? substr(t, i - 1, 1) : "") !~ /[A-Za-z_]/ && substr(t, i + 1, 1) !~ /[A-Za-z_]/) out = out pb
        else out = out ch
    }
    return out
}
function pr(n, md,    t, a, b, op) {
    if (n in HOIST) return HOIST[n]
    t = NT_[n]
    if (t == "n") return (NV[n] ~ /\./ ? NV[n] : NV[n] ".0")
    if (t == "v") return NV[n]
    if (t == "k") return NV[n]
    if (t == "u") return "-" wrap(NL[n], 5, md)   # `-x**2` is `(-x)**2` in Vetra (conventions, constants and operators, section 2.4): the operand of a negation that is a power is parenthesised, `-(x**2)`
    if (t == "a") return NV[n] "(" pr(NL[n], md) ")"
    if (t == "f") return callstr(NV[n], pr(NL[n], md), (NRt[n] ? pr(NRt[n], md) : ""), md)
    op = NV[n]
    if (op == "**") {
        a = wrap(NL[n], 9, md)
        if (md == 2 && NT_[NRt[n]] == "n" && NV[NRt[n]] == "2") return "(" wrap(NL[n], 3, md) " * " wrap(NL[n], 3, md) ")"
        b = (NT_[NRt[n]] == "n" ? NV[NRt[n]] : pr(NRt[n], md)); if (NT_[NRt[n]] != "n" && NT_[NRt[n]] != "v" && NT_[NRt[n]] != "k") b = "(" b ")"
        return a "**" b
    }
    if (op == "+" || op == "-") return wrap(NL[n], 1, md) " " op " " wrap(NRt[n], (op == "-" ? 2 : 1), md)
    if (op == "*") return wrap(NL[n], 2, md) " * " wrap(NRt[n], 3, md)
    return wrap(NL[n], 2, md) " / " wrap(NRt[n], 3, md)
}
# ---------------------------------------------------------------- evaluation (used only by the self check and the lookup tables)
function evl(n,    t, a, b, op, c, r, k) {
    if (EVBAD) return 0
    t = NT_[n]
    if (t == "n") return NV[n] + 0
    if (t == "k") return (NV[n] == "pi" ? PIV : EV)
    if (t == "v") return VAL[NV[n]]
    if (t == "u") return -evl(NL[n])
    if (t == "a") return absev(NV[n], evl(NL[n]))
    if (t == "f") { a = evl(NL[n]); b = (NRt[n] ? evl(NRt[n]) : 0); return fev(NV[n], a, b) }
    a = evl(NL[n]); b = evl(NRt[n]); op = NV[n]
    if (op == "+") return a + b
    if (op == "-") return a - b
    if (op == "*") return a * b
    if (op == "/") { if (b == 0) { EVBAD = 1; return 0 } return a / b }
    return powv(a, b)
}
function absev(nm, u,    c) {
    c = nm; sub(/^d+/, "", c)
    if (nm == c) { if (c == "f" || c == "u" || c == "F") return sin(u); if (c == "g" || c == "v" || c == "G") return u * u + 1; return exp(u / 2) }
    if (nm == "d" c) { if (c == "f" || c == "u" || c == "F") return cos(u); if (c == "g" || c == "v" || c == "G") return 2 * u; return 0.5 * exp(u / 2) }
    if (c == "f" || c == "u" || c == "F") return -sin(u); if (c == "g" || c == "v" || c == "G") return 2; return 0.25 * exp(u / 2)
}
function powv(a, b,    r, i, m) {
    if (a == 0) { if (b > 0) return 0; EVBAD = 1; return 0 }
    if (b == int(b) && b >= -64 && b <= 64) { r = 1; m = (b < 0 ? -b : b); for (i = 0; i < m; i++) r *= a; if (b < 0) { if (r == 0) { EVBAD = 1; return 0 } r = 1 / r } return r }
    if (a < 0) { EVBAD = 1; return 0 }
    r = b * log(a); if (r > 700 || r < -700) { EVBAD = 1; return 0 }
    return exp(r)
}
function lgam(x,    s, t, i) {
    x -= 1; s = LAN[0]; t = x + 7.5
    for (i = 1; i < 9; i++) s += LAN[i] / (x + i)
    return 0.5 * log(2 * PIV) + (x + 0.5) * log(t) - t + log(s)
}
function erfv(x,    s, t, n, sg) {
    sg = 1; if (x < 0) { sg = -1; x = -x }
    if (x > 4) return sg
    s = x; t = x
    for (n = 1; n < 80; n++) { t = -t * x * x / n; s += t / (2 * n + 1) }
    return sg * 2 / sqrt(PIV) * s
}
function digam(x,    r) {
    r = 0; while (x < 6) { r -= 1 / x; x += 1 }
    return r + log(x) - 1 / (2 * x) - 1 / (12 * x * x) + 1 / (120 * x ^ 4) - 1 / (252 * x ^ 6)
}
function fev(c, a, b,    r, i, s) {
    if (a > 1e150 || a < -1e150) { EVBAD = 1; return 0 }
    if (c == "exp") { if (a > 700) { EVBAD = 1; return 0 } return exp(a) }
    if (c == "log") { if (a <= 0) { EVBAD = 1; return 0 } return log(a) }
    if (c == "sin") return sin(a)
    if (c == "cos") return cos(a)
    if (c == "tan") { r = cos(a); if (r == 0) { EVBAD = 1; return 0 } return sin(a) / r }
    if (c == "cot") { r = sin(a); if (r == 0) { EVBAD = 1; return 0 } return cos(a) / r }
    if (c == "sec") { r = cos(a); if (r == 0) { EVBAD = 1; return 0 } return 1 / r }
    if (c == "csc") { r = sin(a); if (r == 0) { EVBAD = 1; return 0 } return 1 / r }
    if (c == "asin") { if (a > 1 || a < -1) { EVBAD = 1; return 0 } return atan2(a, sqrt(1 - a * a)) }
    if (c == "acos") { if (a > 1 || a < -1) { EVBAD = 1; return 0 } return atan2(sqrt(1 - a * a), a) }
    if (c == "atan") return atan2(a, 1)
    if (c == "sinh") { if (a > 700 || a < -700) { EVBAD = 1; return 0 } return (exp(a) - exp(-a)) / 2 }
    if (c == "cosh") { if (a > 700 || a < -700) { EVBAD = 1; return 0 } return (exp(a) + exp(-a)) / 2 }
    if (c == "tanh") { if (a > 300) return 1; if (a < -300) return -1; return (exp(2 * a) - 1) / (exp(2 * a) + 1) }
    if (c == "asinh") return log(a + sqrt(a * a + 1))
    if (c == "acosh") { if (a < 1) { EVBAD = 1; return 0 } return log(a + sqrt(a * a - 1)) }
    if (c == "atanh") { if (a >= 1 || a <= -1) { EVBAD = 1; return 0 } return 0.5 * log((1 + a) / (1 - a)) }
    if (c == "sqrt") { if (a < 0) { EVBAD = 1; return 0 } return sqrt(a) }
    if (c == "cbrt") { if (a == 0) return 0; return (a < 0 ? -1 : 1) * exp(log(a < 0 ? -a : a) / 3) }
    if (c == "abs") return (a < 0 ? -a : a)
    if (c == "sign") return (a > 0 ? 1 : (a < 0 ? -1 : 0))
    if (c == "erf") { if (a > 4 || a < -4) { EVBAD = 1; return 0 } return erfv(a) }
    if (c == "erfc") { if (a > 4 || a < -4) { EVBAD = 1; return 0 } return 1 - erfv(a) }
    if (c == "Gamma") { if (a <= 0 && a == int(a)) { EVBAD = 1; return 0 } if (a < 0.5) return PIV / (sin(PIV * a) * fev("Gamma", 1 - a, 0)); return exp(lgam(a)) }
    if (c == "lgamma") { if (a <= 0) { EVBAD = 1; return 0 } return lgam(a) }
    if (c == "psi") { if (a <= 0) { EVBAD = 1; return 0 } return digam(a) }
    if (c == "sigmoid") { if (a > 700 || a < -700) { EVBAD = 1; return 0 } return 1 / (1 + exp(-a)) }
    if (c == "relu") return (a > 0 ? a : 0)
    if (c == "softplus") { if (a > 30) return a; return log(1 + exp(a)) }
    if (c == "silu") { if (a < -700) { EVBAD = 1; return 0 } return a / (1 + exp(-a)) }
    if (c == "gelu") { if (a > 4 || a < -4) { EVBAD = 1; return 0 } return 0.5 * a * (1 + erfv(a / sqrt(2))) }
    if (c == "softsign") return a / (1 + (a < 0 ? -a : a))
    if (c == "log2") { if (a <= 0) { EVBAD = 1; return 0 } return log(a) / log(2) }
    if (c == "log10") { if (a <= 0) { EVBAD = 1; return 0 } return log(a) / log(10) }
    if (c == "log1p") { if (a <= -1) { EVBAD = 1; return 0 } return log(1 + a) }
    if (c == "expm1") { if (a > 700) { EVBAD = 1; return 0 } return exp(a) - 1 }
    if (c == "max") return (a > b ? a : b)
    if (c == "min") return (a < b ? a : b)
    if (c == "atan2") return atan2(a, b)
    if (c == "hypot") return sqrt(a * a + b * b)
    if (c == "pow") return powv(a, b)
    EVBAD = 1; NOEVAL = 1; return 0
}
function otherval(w,    k) { k = index("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ", substr(w, 1, 1)); return 0.45 + 0.19 * (k % 7) + 0.01 * length(w) }
function noeval_scan(n,    t) {
    t = NT_[n]
    if (t == "f") { if (!(NV[n] ~ /^(exp|log|sin|cos|tan|cot|sec|csc|asin|acos|atan|sinh|cosh|tanh|asinh|acosh|atanh|sqrt|cbrt|abs|sign|erf|erfc|Gamma|lgamma|psi|sigmoid|relu|softplus|silu|gelu|softsign|log2|log10|log1p|expm1|max|min|atan2|hypot|pow)$/)) return 1; if (noeval_scan(NL[n])) return 1; if (NRt[n] && noeval_scan(NRt[n])) return 1; return 0 }
    if (t == "b") return noeval_scan(NL[n]) || noeval_scan(NRt[n])
    if (t == "u" || t == "a") return noeval_scan(NL[n])
    return 0
}
# value of tree n at variable dv = x0 (other variables from otherval); sets EVBAD
function evat(n, dv, x0,    i) {
    EVBAD = 0
    for (i = 1; i <= nvall; i++) VAL[VARALL[i]] = otherval(VARALL[i])
    VAL[dv] = x0
    return evl(n)
}
# compare derivative tree g with central difference of tree f; returns "ok", "bad" or "unk"
function selfcheck(f, g, dv,    pts, np, i, x0, h, fp, fm, gv, cd, valid, fail, tol) {
    np = split("0.3 0.55 0.8 1.15 1.6 -0.35 -0.9 2.2 0.12 -1.7", pts, " ")
    valid = 0; fail = 0
    for (i = 1; i <= np; i++) {
        x0 = pts[i]; h = 1e-5 * (x0 < 0 ? -x0 : x0); if (h < 1e-5) h = 1e-5
        fp = evat(f, dv, x0 + h); if (EVBAD) continue
        fm = evat(f, dv, x0 - h); if (EVBAD) continue
        gv = evat(g, dv, x0); if (EVBAD) continue
        cd = (fp - fm) / (2 * h)
        valid++
        tol = 2e-5 * (1 + (cd < 0 ? -cd : cd)) * (1 + (x0 < 0 ? -x0 : x0))
        if ((gv - cd) > tol || (cd - gv) > tol) fail++
    }
    if (valid < 2) return "unk"
    return (fail ? "bad" : "ok")
}
# ---------------------------------------------------------------- candidate strings
function cutat(s, pat,    p) { p = match(s, pat); if (p > 0) return substr(s, 1, p - 1); return s }
function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
function addc(s) { s = trim(s); if (s != "" && !(s in CSEEN)) { CSEEN[s] = 1; nc++; CAND[nc] = s } }
function cands(s, isder,    t, p, q, u, l) {
    delete CSEEN; nc = 0
    t = s
    addc(t); addc(cutat(t, ";")); addc(cutat(t, ", ")); addc(cutat(t, " for ")); addc(cutat(t, " where ")); addc(cutat(t, " if "))
    p = index(t, ": "); if (p > 0 && substr(t, 1, p - 1) !~ /[()=]/) { u = substr(t, p + 2); addc(u); addc(cutat(u, ";")); addc(cutat(u, ", ")); addc(cutat(u, " for ")) }
    if (!isder) { if (t ~ /\)'$/) { u = t; sub(/'$/, "", u); addc(u); if (index(u, ": ") > 0 && substr(u, 1, index(u, ": ") - 1) !~ /[()=]/) addc(substr(u, index(u, ": ") + 2)) } }
    p = index(t, " = ")
    if (p > 0) { u = substr(t, p + 3); addc(u); addc(cutat(u, ";")); addc(cutat(u, ", ")); addc(cutat(u, " for ")); if (!isder) addc(substr(t, 1, p - 1)) }
    q = 0; l = t; while ((p = index(l, " = ")) > 0) { q += p + 2; l = substr(l, p + 3) } if (q > 0) { addc(l); addc(cutat(l, ";")); addc(cutat(l, ", ")) }
    if (isder) { n = nc; for (p = 1; p <= n; p++) { u = CAND[p]; if (u ~ /^g[a-z]* \* /) { sub(/^g[a-z]* \* /, "", u); addc(u) } if (u ~ /^g[a-z]* = g \* /) { sub(/^g[a-z]* = g \* /, "", u); addc(u) } } }
}
# ---------------------------------------------------------------- csv helpers
function csvsplit(rec, F,    i, n, c, q, cur, len) {
    n = 0; cur = ""; q = 0; len = length(rec)
    for (i = 1; i <= len; i++) {
        c = substr(rec, i, 1)
        if (q) { if (c == "\"") { if (substr(rec, i + 1, 1) == "\"") { cur = cur "\""; i++ } else q = 0 } else cur = cur c }
        else if (c == "\"") q = 1
        else if (c == ",") { F[++n] = cur; cur = "" }
        else cur = cur c
    }
    F[++n] = cur
    return n
}
function csvq(s) { gsub(/"/, "\"\"", s); return "\"" s "\"" }
function cell(s) { if (s ~ /[",\n]/) return csvq(s); return s }
# ---------------------------------------------------------------- form construction
function varparams(    i, s) { s = ""; for (i = 1; i <= nvall; i++) s = s (i > 1 ? ", " : "") "float64 " VARALL[i]; return s }
function allparams(    i, s, k, nm) {
    s = ""
    for (nm in ABSALL) s = s (s != "" ? ", " : "") "fn(float64) -> float64 " nm
    for (i = 1; i <= nvall; i++) s = s (s != "" ? ", " : "") "float64 " VARALL[i]
    return s
}
function allargs(    i, s, nm) {
    s = ""
    for (nm in ABSALL) s = s (s != "" ? ", " : "") nm
    for (i = 1; i <= nvall; i++) s = s (s != "" ? ", " : "") VARALL[i]
    return s
}
function addform(s) { if (s != "" && !(s in FSEEN) && nf < 10) { FSEEN[s] = 1; nf++; FORM[nf] = s } }
function hoistcalls(n, k,    t) {   # post-order hoisting of call nodes except the root; returns count
    t = NT_[n]
    if (t == "b") { hoistcalls(NL[n]); hoistcalls(NRt[n]) }
    else if (t == "u") hoistcalls(NL[n])
    else if (t == "f" || t == "a") { hoistcalls(NL[n]); if (NRt[n]) hoistcalls(NRt[n]); if (n != root) { hc++; TMPN[hc] = n } }
}
function tempbody(md,    i, s, nm) {
    delete HOIST; hc = 0; hoistcalls(root)
    if (hc == 0 && NT_[root] == "b") { if (NT_[NL[root]] != "n" && NT_[NL[root]] != "v" && NT_[NL[root]] != "k") TMPN[++hc] = NL[root]; if (NT_[NRt[root]] != "n" && NT_[NRt[root]] != "v" && NT_[NRt[root]] != "k") TMPN[++hc] = NRt[root] }
    if (hc == 0) return ""
    s = ""
    for (i = 1; i <= hc; i++) { nm = "t" i; s = s "float64 " nm " <- " pr(TMPN[i], md) "; "; HOIST[TMPN[i]] = nm }
    s = s "y <- " pr(root, md)
    delete HOIST
    return s
}
function lutform(f, dv, pid,    cand, nd, d, k, i, ok, lo, hi, step, s, vals, K, nm) {
    K = 32
    nd = split("-4 4|0.05 8|0.01 1|-1 1|1 9|0 6.283185307179586", cand, "|")
    for (d = 1; d <= nd; d++) {
        split(cand[d], lh, " "); lo = lh[1]; hi = lh[2]; step = (hi - lo) / K; ok = 1
        for (i = 0; i <= K; i++) { vals[i] = evat(f, dv, lo + i * step); if (EVBAD) { ok = 0; break } }
        if (ok) { LUTLO = lo; LUTHI = hi; for (i = 0; i <= K; i++) LUTV[i] = vals[i]; return 1 }
    }
    return 0
}
function lutvals(f, dv, deriv,    i, x0, h, fp, fm, step) {
    step = (LUTHI - LUTLO) / 32
    for (i = 0; i <= 32; i++) {
        x0 = LUTLO + i * step; h = 1e-5 * (x0 < 0 ? -x0 : x0); if (h < 1e-5) h = 1e-5
        fp = evat(f, dv, x0 + h); fm = evat(f, dv, x0 - h)
        if (EVBAD) { evat(f, dv, x0); fp = evl(f); LUTD[i] = (EVBAD ? 0 : 0); continue }
        LUTD[i] = (fp - fm) / (2 * h)
    }
}
function lutsrc(nm, arr, param,    i, s) {
    s = "$fn:\"" nm "\"(float64 " param ") -> float64 { $buf[float64:33] tab; "
    for (i = 0; i <= 32; i++) s = s "tab[" i "] <- " ff(arr[i]) "; "
    s = s "float64 k <- (" param (LUTLO < 0 ? " + " ff(-LUTLO) : " - " ff(LUTLO)) ") / " ff((LUTHI - LUTLO) / 32) "; int64 i <- num_floor(k) as int64; $if (i < 0) { i <- 0; } $if (i > 31) { i <- 31; } $ret tab[i] + (tab[i + 1] - tab[i]) * (k - (i as float64)); }"
    return s
}
function build_parsed(pid, dom,    md, base, i, s, nm, fnn, A, rc, parts, np, j, params, args, ap, nap, dvn) {
    nm = "seg_" pid
    params = (nabs ? allparams() : varparams()); args = (nabs ? allargs() : allargs())
    s0 = pr(root, 0)
    addform("y <- " pr0(root, 0))
    addform("y <- " pr0(root, 1))
    addform("y <- " pr0(root, 2))
    addform("y <- " pr0(root, 3))
    s = tempbody(0); if (s != "") addform(s)
    addform("$fn:\"" nm "\"(" params ") -> float64 { $ret " pr0(root, 0) "; }; y <- " nm "(" args ")")
    s = tempbody(0); if (s != "") addform("$fn:\"" nm "t\"(" params ") -> float64 { " s "; $ret y; }; y <- " nm "t(" args ")")
    # approximation forms of a root call
    if (NT_[root] == "f" && (NV[root] in AP)) {
        A = pr(NL[root], 0)
        nap = split(AP[NV[root]], ap, "|")
        for (j = 1; j <= nap; j++) addform("y <- " expand(ap[j], A, ""))
    }
    # lookup table form
    if (!nabs && nvall == 1 && !NOEV && lutform(root, VARALL[1], pid)) {
        for (i = 0; i <= 32; i++) LUTX[i] = LUTV[i]
        addform(lutsrc(nm "_lut", LUTX, VARALL[1]) "; y <- " nm "_lut(" VARALL[1] ")")
    }
    # elementwise form
    if (dom == "ML" && !nabs && nvall == 1) {
        v1 = VARALL[1]; vi = v1 "[i]"
        ssv = pr(root, 0); s = ewise(ssv, v1)
        addform(s)
    }
}
function ewise(ssv, v1,    out, i, ch, w, j, n) {
    out = ""; n = length(ssv); i = 1
    while (i <= n) {
        ch = substr(ssv, i, 1)
        if (ch ~ /[A-Za-z_]/) { j = i; while (j <= n && substr(ssv, j, 1) ~ /[A-Za-z0-9_]/) j++; w = substr(ssv, i, j - i); if (w == v1 && substr(ssv, j, 1) != "(") out = out w "[i]"; else out = out w; i = j }
        else { out = out ch; i++ }
    }
    return "$var: int64 i <- 0; $while (i < n) { y[i] <- " out "; i <- i + 1; }"
}
function build_generic(pid, dom, expr,    nm, q) {
    nm = "seg_" pid
    addform("y <- pat_" pid "(x)")
    addform("$fn:\"" nm "\"(fn(float64) -> float64 pat_" pid ", float64 x) -> float64 { $ret pat_" pid "(x); }; y <- " nm "(pat_" pid ", x)")
    if (dom == "ML" || dom == "LA" || dom == "MV" || dom == "VC") {
        lx = tolower(expr)
        if (lx ~ /^(tf\.nn\.|torch\.nn\.functional\.|nn\.)?softmax/) addform("lay_softmax(x, out)")
        if (lx ~ /(matmul|^a b$|^a\*b|^a @ b)/) addform("dlc_matmul(a, b, m, k, n, c)")
        if (lx ~ /^(mse|mean_squared_error|f\.mse_loss)/) addform("r <- lay_mse(p, y)")
        if (lx ~ /cross.?entropy/) addform("r <- lay_cross_entropy(logits, target)")
        if (lx ~ /(transpose|^a\^t|^a\*\*t)/) addform("smm_transpose_ref(a, out, r, c)")
        if (lx ~ /^(dot|inner)/) addform("r <- dlc_dot(a, b)")
        if (lx ~ /^(sum|reduce_sum)/) addform("r <- dlc_sum(a)")
        if (lx ~ /^(mean|reduce_mean)/) addform("r <- dlc_mean(a)")
    }
}
function numeric_seg(fexpr, params, args, dvn,    nm, hv) {
    hv = (index(" " params " ", " float64 h,") || index(" " params " ", " float64 h ") ? "hs" : "h")
    nm = "seg_" curpid "n"
    return "#numeric $fn:\"" nm "\"(" params ") -> float64 { $ret " fexpr "; }; " hv " <- 6.0554544523933395e-6 * (fabs(" dvn ") + 1.0 + fabs(fabs(" dvn ") - 1.0)) / 2.0; dy <- (" nm "(" shiftargs(args, dvn, "+", hv) ") - " nm "(" shiftargs(args, dvn, "-", hv) ")) / (2.0 * " hv ")"
}
function shiftargs(args, dvn, op, hv,    n, a, i, s) {
    n = split(args, a, ", "); s = ""
    for (i = 1; i <= n; i++) s = s (i > 1 ? ", " : "") (a[i] == dvn ? dvn " " op " " hv : a[i])
    return s
}
function hexof(seg) { if (seg in HEX) return HEX[seg]; return "none" }
# ---------------------------------------------------------------- main
function trunc40(rec,    i, n, c, q, k) {   # raw text of the first 40 fields (idempotent re-runs)
    n = length(rec); q = 0; k = 1
    for (i = 1; i <= n; i++) { c = substr(rec, i, 1); if (c == "\"") q = !q; else if (c == "," && !q) { k++; if (k == 41) return substr(rec, 1, i - 1) } }
    return rec
}
function process(rec,    F, nf0, pid, dom, kind, expr, deriv, i, k, ec, dc, d, ok, status, dparsed, droot, dtxt, tag, dseg, dvn, fparams, fargs, hx, pidn, lab) {
    nf0 = csvsplit(rec, F)
    if (nf0 > 40) { rec = trunc40(rec); nf0 = csvsplit(rec, F) }
    pid = F[1]; sub(/^0x/, "", pid); pid = "p" tolower(pid)
    curpid = pid; dom = F[7]; kind = F[15]; expr = F[16]; deriv = F[17]
    PKOK = 0; nn = 0; root = 0; nvall = 0; delete VARALL; delete ABSALL; delete ABSUSED; nf = 0; delete FSEEN; delete FORM; EVBAD = 0; NOEV = 0
    cands(expr, 0)
    ne = nc; for (i = 1; i <= ne; i++) EC[i] = CAND[i]
    for (i = 1; i <= ne && !root; i++) { nn = 0; r = parse(EC[i]); if (r && (nv >= 1 || kind != "Rule")) { root = r } }
    if (root) {
        nn0 = nn; cexp = (nv == 0); for (k in ABSUSED) cexp = 0
        for (i = 1; i <= nv; i++) VARALL[i] = VARL[i]; nvall = nv
        for (k in ABSUSED) ABSALL[k] = 1
        nabs = 0; for (k in ABSALL) nabs++
        if (nvall == 0 && nabs == 0) { dvn = "x" } 
        # differentiation variable: x when present else first
        dvn = VARALL[1]; for (i = 1; i <= nvall; i++) if (VARALL[i] == "x") dvn = "x"
        if (nvall == 0) { nvall = 1; VARALL[1] = "x"; dvn = "x" }
        NOEV = noeval_scan(root)
        nv_save = nvall
        build_parsed(pid, dom)
        PKOK = 0; if (kind == "Rule") packbuild(pid, dvn)
        # derivative
        status = "none"; droot = 0
        cands(deriv, 1)
        nd = nc; for (i = 1; i <= nd; i++) DC[i] = CAND[i]
        for (i = 1; i <= nd; i++) {
            delete VARSEEN; save_nn = nn
            d = parse(DC[i])
            if (!d) { nn = save_nn; continue }
            # extend variable and abstract sets for the derivative text
            for (k in ABSUSED) ABSALL[k] = 1
            for (k = 1; k <= nv; k++) if (!(VARL[k] in KNOWN)) { }
            bad_extra = 0
            for (k = 1; k <= nv; k++) { found = 0; for (j = 1; j <= nvall; j++) if (VARALL[j] == VARL[k]) found = 1; if (!found) bad_extra = 1 }
            if (bad_extra) { nn = save_nn; continue }
            if (cexp) { if (NT_[d] == "n" && NV[d] + 0 == 0) { droot = d; status = "ok"; break } nn = save_nn; continue }
            if (NOEV || noeval_scan(d)) { if (!droot) { droot = d; status = "unk" } continue }
            ok = selfcheck(root, d, dvn)
            if (ok == "ok") { droot = d; status = "ok"; break }
            if (!droot) { }
        }
        nabs = 0; for (k in ABSALL) nabs++
        fparams = (nabs ? allparams() : varparams()); fargs = allargs()
        # derivative segment
        if (status == "ok") {
            dseg = "dy <- " pr0(droot, 0)
            if (nabs) dseg = "$fn:\"seg_" pid "d\"(" fparams ") -> float64 { $ret " pr0(droot, 0) "; }; dy <- seg_" pid "d(" fargs ")"
            dseg = "#exact " dseg; tag = "exact"
        } else {
            tag = ""
            if (!nabs && nvall == 1 && NT_[root] == "f" && (NV[root] in DA) && NT_[NL[root]] == "v") {
                dseg = "#approx dy <- " expand2(DA[NV[root]], dvn); tag = "approx"
            } else if (!nabs && nvall == 1 && !NOEV && lutform(root, dvn, pid)) {
                lutvals(root, dvn); for (i = 0; i <= 32; i++) LD[i] = LUTD[i]
                dseg = "#lookup " lutsrc("seg_" pid "_dlut", LD, dvn) "; dy <- seg_" pid "_dlut(" dvn ")"; tag = "lookup"
            } else { dseg = numeric_seg(pr(root, 0), fparams, fargs, dvn); tag = "numeric" }
        }
    } else {
        build_generic(pid, dom, expr)
        tag = "numeric"
        dseg = "#numeric h <- 6.0554544523933395e-6 * (fabs(x) + 1.0 + fabs(fabs(x) - 1.0)) / 2.0; dy <- (pat_" pid "(x + h) - pat_" pid "(x - h)) / (2.0 * h)"
    }
    if (PKOK) { dseg = PKDSEG; tag = "exact" }
    # assemble
    seg = "["; hx = "["
    for (i = 1; i <= nf; i++) { seg = seg (i > 1 ? ", " : "") FORM[i]; hx = hx (i > 1 ? ", " : "") hexof(FORM[i]) }
    seg = seg "]"; hx = hx "]"
    if (forms_out != "") { for (i = 1; i <= nf; i++) print FORM[i] > forms_out; print substr(dseg, index(dseg, " ") + 1) > forms_out }
    TAGC[tag]++; NF_[nf]++; if (root) PARSED++; else GENERIC++
    DOMTAG[dom "," tag]++
    return rec "," csvq(seg) "," csvq(dseg) "," csvq(hx) "," hexof(substr(dseg, index(dseg, " ") + 1))
}
function expand2(t, v,    out, i, ch) { t = fl(t); out = ""; for (i = 1; i <= length(t); i++) { ch = substr(t, i, 1); if (ch == "x" && (i > 1 ? substr(t, i - 1, 1) : "") !~ /[A-Za-z_]/ && substr(t, i + 1, 1) !~ /[A-Za-z_]/) out = out v; else out = out ch } return out }
NR == 1 { print trunc40($0) ",vetra_segments,vetra_derivative_segment,vbf_hex_segments,vbf_hex_derivative"; next }
{
    rec = $0
    while (gsub(/"/, "&", rec) % 2 == 1) { if ((getline more) <= 0) break; rec = rec "\n" more }
    if (rec ~ /^@/) { print trunc40(rec) ",,,,"; next }   # domain and regex set rows: copied through
    print process(rec)
}
END {
    if (stats != "") {
        for (t in TAGC) print "tag", t, TAGC[t] > stats
        print "parsed", PARSED, "generic", GENERIC > stats
        for (k in NF_) print "forms", k, NF_[k] > stats
        for (k in DOMTAG) print "domtag", k, DOMTAG[k] > stats
    }
}
function unparen(t,    i, d, n, c) {   # drop one pair of parentheses that encloses the whole text
    n = length(t)
    if (substr(t, 1, 1) != "(" || substr(t, n) != ")") return t
    d = 0
    for (i = 1; i <= n; i++) { c = substr(t, i, 1); if (c == "(") d++; else if (c == ")") { d--; if (d == 0 && i < n) return t } }
    return substr(t, 2, n - 2)
}
function pr0(n, md) { return unparen(pr(n, md)) }
# float literals: an integer constant in a float expression is written with a decimal point (the exponent of ** stays an integer)
function fl(s,    out, i, n, c, j, p, run) {
    out = ""; n = length(s); i = 1
    while (i <= n) {
        c = substr(s, i, 1)
        if (c ~ /[0-9]/ && (i == 1 || substr(s, i - 1, 1) !~ /[A-Za-z0-9_.]/)) {
            j = i; while (j <= n && substr(s, j, 1) ~ /[0-9.]/) j++
            run = substr(s, i, j - i)
            if (run !~ /\./ && substr(s, j, 1) !~ /[A-Za-z_]/ && !(i > 2 && substr(s, i - 2, 2) == "**")) run = run ".0"
            out = out run; i = j
        } else if (c ~ /[A-Za-z_]/) {
            j = i; while (j <= n && substr(s, j, 1) ~ /[A-Za-z0-9_]/) j++
            out = out substr(s, i, j - i); i = j
        } else { out = out c; i++ }
    }
    return out
}
function ff(v,    s) { s = sprintf("%.9g", v); if (s !~ /[.e]/) s = s ".0"; return s }
# ---------------------------------------------------------------- pack forms (docs/conventions/struct,classes-and-functions.md section 30.7)
# The rule rows (kind Rule) whose expression is a superposition (sum, difference, constant multiple, linear combination) of abstract function calls of the differentiation variable, a product of such
# calls, or a chain f(g(..(x))) get the pack forms: the `$fn` definition of superposition_rule, multivariate_product_rule or chain_rule, a wrapper over the row's parameters, and the call with the pack
# syntax. The derivative segment is written with the same functions when the value of the pack derivative equals the central difference of the expression on the sample callables (selfcheck: f = sin,
# g = u * u + 1, h = exp(u / 2) with their analytic derivatives, the check of the `#exact` tag).
function pdef(which) {
    if (which == "sup") return "$fn: \"superposition_rule\"($var *const, $callable *func, $var *args, $var **kwargs){ $var out <- 0; for ({c, f, ag, kag} <- {*const, *func, *args, **kwargs}){ out <- out + c * f(*ag, **kag); } $ret out; }"
    if (which == "prod") return "$fn: \"multivariate_product_rule\"($callable *func, $var *args, $var **kwargs){ $var out = 1; for ({f, ag, kag} <- {*func, *args, **kwargs}){ out <- out * f(*ag, **kag); } $ret out; }"
    return "$fn: \"chain_rule\"($callable *func, $var *args, $var **kwargs){ $var out <- func[0](*args[0], **kwargs[0]); func.pop($idx:0); args.pop($idx:0); kwargs.pop($idx:0); for ({f, ag, kag} <- {*func, *args, **kwargs}){ out <- f(out); } $ret out; }"
}
function pk_isleafcoef(n) { return (NT_[n] == "n" || NT_[n] == "v" || NT_[n] == "k" || (NT_[n] == "u" && NT_[NL[n]] == "n")) }
function pk_argok(a, dv) { return (NT_[NL[a]] == "v" && NV[NL[a]] == dv) }
# terms of a sum: PKN terms, each a coefficient node PKC (0: one), a sign PKS and the abstract call PKA; 1 when the whole tree is such a sum
function pk_sup(n, sg, dv,    t, l, r, cn, an) {
    t = NT_[n]
    if (t == "b" && (NV[n] == "+" || NV[n] == "-")) { if (!pk_sup(NL[n], sg, dv)) return 0; return pk_sup(NRt[n], (NV[n] == "-" ? -sg : sg), dv) }
    if (t == "u") return pk_sup(NL[n], -sg, dv)
    cn = 0; an = 0
    if (t == "a") an = n
    else if (t == "b" && NV[n] == "*") {
        if (pk_isleafcoef(NL[n]) && NT_[NRt[n]] == "a") { cn = NL[n]; an = NRt[n] }
        else if (pk_isleafcoef(NRt[n]) && NT_[NL[n]] == "a") { cn = NRt[n]; an = NL[n] }
    }
    if (!an || !pk_argok(an, dv) || PKN >= 8) return 0
    PKN++; PKC[PKN] = cn; PKS[PKN] = sg; PKA[PKN] = an
    return 1
}
function pk_prod(n, dv) {
    if (NT_[n] == "b" && NV[n] == "*") { if (!pk_prod(NL[n], dv)) return 0; return pk_prod(NRt[n], dv) }
    if (NT_[n] != "a" || !pk_argok(n, dv) || PKN >= 8) return 0
    PKN++; PKA[PKN] = n
    return 1
}
function pk_ctext(i,    s) {
    if (PKC[i] == 0) s = "1.0"; else s = pr(PKC[i], 0)
    if (PKS[i] < 0) { if (substr(s, 1, 1) == "-") s = substr(s, 2); else s = "-" s }
    return s
}
function pk_ctree(i,    c) {
    c = (PKC[i] == 0 ? newn("n", "1", 0, 0) : PKC[i])
    if (PKS[i] < 0) c = newn("u", "-", c, 0)
    return c
}
function pk_empties(k,    i, s) { s = ""; for (i = 1; i <= k; i++) s = s (i > 1 ? ", " : "") "{}"; return s }
function pk_word(s, w) { return (s ~ ("(^|[^A-Za-z0-9_])" w "([^A-Za-z0-9_]|$)")) }
# parameters (the callables used by the call text, then the variables) and arguments of a wrapper
function pk_params(call, k,    i, s, nm, a) {
    s = ""; PKARGS = ""
    for (i = 1; i <= PKNN; i++) { nm = PKNM[i]; if (pk_word(call, nm)) { s = s (s != "" ? ", " : "") "fn(float64) -> float64 " nm; PKARGS = PKARGS (PKARGS != "" ? ", " : "") nm } }
    for (i = 1; i <= nvall; i++) { s = s (s != "" ? ", " : "") "float64 " VARALL[i]; PKARGS = PKARGS (PKARGS != "" ? ", " : "") VARALL[i] }
    return s
}
function pk_form(defs, call, nm,    p) {
    p = pk_params(call)
    return defs "; $fn:\"" nm "\"(" p ") -> float64 { $ret " call "; }; y <- " nm "(" PKARGS ")"
}
function pk_dform(defs, call, nm,    p) {
    p = pk_params(call)
    return defs "; $fn:\"" nm "\"(" p ") -> float64 { $ret " call "; }; dy <- " nm "(" PKARGS ")"
}
function pk_addname(w,    i) { for (i = 1; i <= PKNN; i++) if (PKNM[i] == w) return; PKNN++; PKNM[PKNN] = w }
# builds the pack forms of the parsed row; sets PKOK and PKDSEG
function packbuild(pid, dvn,    i, j, k, n, t, vals, dvals, cs, as, gs, ks, sumt, dt, ft, pt, nm, s, d, ok, df, ch, lvl, a, nodes, names, defs, term, term2, fac)
{
    PKOK = 0; PKDSEG = ""; PKN = 0; PKNN = 0; delete PKNM
    if (nvall < 1 || !nabs) return
    nm = "seg_" pid
    if (NT_[root] != "a" && pk_sup(root, 1, dvn)) {
        n = PKN
        for (i = 1; i <= n; i++) pk_addname(NV[PKA[i]])
        for (i = 1; i <= n; i++) pk_addname("d" NV[PKA[i]])
        cs = ""; vals = ""; dvals = ""; as = ""
        for (i = 1; i <= n; i++) { cs = cs (i > 1 ? ", " : "") pk_ctext(i); vals = vals (i > 1 ? ", " : "") NV[PKA[i]]; dvals = dvals (i > 1 ? ", " : "") "d" NV[PKA[i]]; as = as (i > 1 ? ", " : "") "{" pr(NL[PKA[i]], 0) "}" }
        defs = pdef("sup")
        addform(pk_form(defs, "superposition_rule({" cs "}, {" vals "}, {" as "}, {" pk_empties(n) "})", nm "p"))
        # derivative tree: sum of coefficient times the derivative callable
        for (i = 1; i <= n; i++) { term = newn("b", "*", pk_ctree(i), newn("a", "d" NV[PKA[i]], NL[PKA[i]])); sumt = (i == 1 ? term : newn("b", "+", sumt, term)) }
        PKDTREE = sumt
        PKDCALL = "superposition_rule({" cs "}, {" dvals "}, {" as "}, {" pk_empties(n) "})"
        PKDEFS = defs
    } else if (NT_[root] != "a" && pk_prodok(dvn)) {
        n = PKN
        for (i = 1; i <= n; i++) pk_addname(NV[PKA[i]])
        for (i = 1; i <= n; i++) pk_addname("d" NV[PKA[i]])
        vals = ""; as = ""
        for (i = 1; i <= n; i++) { vals = vals (i > 1 ? ", " : "") NV[PKA[i]]; as = as (i > 1 ? ", " : "") "{" pr(NL[PKA[i]], 0) "}" }
        defs = pdef("prod")
        addform(pk_form(defs, "multivariate_product_rule({" vals "}, {" as "}, {" pk_empties(n) "})", nm "p"))
        PKDCALL = ""
        for (j = 1; j <= n; j++) {
            dvals = ""
            for (i = 1; i <= n; i++) dvals = dvals (i > 1 ? ", " : "") (i == j ? "d" : "") NV[PKA[i]]
            PKDCALL = PKDCALL (j > 1 ? " + " : "") "multivariate_product_rule({" dvals "}, {" as "}, {" pk_empties(n) "})"
            fac = 0
            for (i = 1; i <= n; i++) { t = (i == j ? newn("a", "d" NV[PKA[i]], NL[PKA[i]]) : PKA[i]); fac = (fac == 0 ? t : newn("b", "*", fac, t)) }
            sumt = (j == 1 ? fac : newn("b", "+", sumt, fac))
        }
        PKDTREE = sumt
        PKDEFS = defs
    } else if (NT_[root] == "a") {
        # chain: the outermost call is the root; PKA[1] is the innermost
        n = 0; a = root
        while (NT_[a] == "a") { n++; nodes[n] = a; a = NL[a]; if (n > 7) return }
        if (!(NT_[a] == "v" && NV[a] == dvn)) return
        # innermost first
        for (i = 1; i <= n; i++) { PKA[i] = nodes[n + 1 - i]; pk_addname(NV[PKA[i]]) }
        for (i = 1; i <= n; i++) pk_addname("d" NV[PKA[i]])
        vals = ""; as = ""
        for (i = 1; i <= n; i++) { vals = vals (i > 1 ? ", " : "") NV[PKA[i]]; as = as (i > 1 ? ", " : "") (i == 1 ? "{" dvn "}" : "{}") }
        defs = pdef("chain")
        addform(pk_form(defs, "chain_rule({" vals "}, {" as "}, {" pk_empties(n) "})", nm "p"))
        # derivative: product of the derivatives, each at the value of the chain below it
        dvals = ""; as = ""
        for (i = 1; i <= n; i++) {
            dvals = dvals (i > 1 ? ", " : "") "d" NV[PKA[i]]
            if (i == 1) as = "{" dvn "}"
            else {
                vals = ""; ch = ""
                for (j = 1; j < i; j++) { vals = vals (j > 1 ? ", " : "") NV[PKA[j]]; ch = ch (j > 1 ? ", " : "") (j == 1 ? "{" dvn "}" : "{}") }
                as = as ", {chain_rule({" vals "}, {" ch "}, {" pk_empties(i - 1) "})}"
            }
            t = newn("a", "d" NV[PKA[i]], NL[PKA[i]])
            sumt = (i == 1 ? t : newn("b", "*", sumt, t))
        }
        PKDTREE = sumt
        PKDCALL = "multivariate_product_rule({" dvals "}, {" as "}, {" pk_empties(n) "})"
        PKDEFS = pdef("prod") "; " defs
    } else return
    if (selfcheck(root, PKDTREE, dvn) == "ok") {
        PKOK = 1
        PKDSEG = "#exact " pk_dform(PKDEFS, PKDCALL, nm "pd")
    }
}
function pk_prodok(dv) { PKN = 0; if (!pk_prod(root, dv)) return 0; return (PKN >= 2) }
