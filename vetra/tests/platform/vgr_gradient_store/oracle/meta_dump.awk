# meta_dump.awk : independent oracle of the derivative metadata (section 25 of gradient-stores.md). Reads derivatives-unified.csv and prints the same lines as
# the store tool command dump-meta: one "row" line per entry row, the "num" lines of the numeric fallback rows, one "branch" line per tree branch and the "counts" line.
# Usage: awk -f meta_dump.awk SOURCE.csv 2>/dev/null          (library functions of awk: exp log sin cos atan2 sqrt int; the rest is written out here)
# A different method from the store builder: strings instead of byte offsets, recursion instead of node passes, library math instead of the kernel.
function bad(x) { return !(x < 1e22 && x > -1e22) }
function fin(v) { return bad(v) ? NAN : v }
function fl(x,   t) { if (bad(x)) return NAN; t = int(x); if (t > x) t = t - 1; return t }
function absv(x) { return x < 0 ? -x : x }
function fdiv(a, b) { if (b == 0) return NAN; return a / b }
function fpow(a, b,   r, n, i) {
    if (a != a || b != b) return NAN
    if (fl(b) == b && absv(b) <= 64) { r = 1; n = absv(b); for (i = 0; i < n; i++) r = r * a; if (b < 0) { if (r == 0) return NAN; return 1 / r } return r }
    if (a > 0) return exp(b * log(a))
    if (a == 0 && b > 0) return 0
    return NAN
}
function fsin(x) { if (x != x || x > 100000 || x < -100000) return NAN; return sin(x) }
function fcos(x) { if (x != x || x > 100000 || x < -100000) return NAN; return cos(x) }
function fexp(x) { if (x != x || x > 709) return NAN; if (x < -745) return 0; return exp(x) }
function fln(x) { if (x != x || x <= 0 || x > 1e22) return NAN; return log(x) }
function fsqrt(x) { if (x != x || x < 0 || x > 1e22) return NAN; return sqrt(x) }
function fatan(x) { if (x != x) return NAN; return atan2(x, 1) }
function fasin(a) { if (a != a || a > 1 || a < -1) return NAN; if (a == 1) return PIO2; if (a == -1) return -PIO2; return atan2(a, sqrt(1 - a * a)) }
function fsinh(a) { return (fexp(a) - fexp(-a)) / 2 }
function fcosh(a) { return (fexp(a) + fexp(-a)) / 2 }
function fasinh(a) { if (a < 0) return -fasinh(-a); return fln(a + fsqrt(a * a + 1)) }
function fcall(f, a, b,   v) {
    v = NAN
    if (f == "exp") v = fexp(a)
    else if (f == "ln") v = fln(a)
    else if (f == "log2") v = fln(a) / LN2
    else if (f == "log10") v = fln(a) / LN10
    else if (f == "sqrt") v = fsqrt(a)
    else if (f == "cbrt") { if (a != a) v = NAN; else if (a == 0) v = 0; else if (a > 0) v = exp(log(a) / 3); else v = -exp(log(-a) / 3) }
    else if (f == "sin") v = fsin(a)
    else if (f == "cos") v = fcos(a)
    else if (f == "tan") v = fdiv(fsin(a), fcos(a))
    else if (f == "cot") v = fdiv(fcos(a), fsin(a))
    else if (f == "sec") v = fdiv(1, fcos(a))
    else if (f == "csc") v = fdiv(1, fsin(a))
    else if (f == "asin") v = fasin(a)
    else if (f == "acos") v = PIO2 - fasin(a)
    else if (f == "atan") v = fatan(a)
    else if (f == "sinh") v = fsinh(a)
    else if (f == "cosh") v = fcosh(a)
    else if (f == "tanh") { if (a > 20) v = 1; else if (a < -20) v = -1; else v = fsinh(a) / fcosh(a) }
    else if (f == "coth") v = fdiv(fcosh(a), fsinh(a))
    else if (f == "sech") v = fdiv(1, fcosh(a))
    else if (f == "csch") v = fdiv(1, fsinh(a))
    else if (f == "asinh") v = fasinh(a)
    else if (f == "acosh") { if (a < 1) v = NAN; else v = fln(a + fsqrt(a * a - 1)) }
    else if (f == "atanh") { if (a >= 1 || a <= -1) v = NAN; else v = 0.5 * fln((1 + a) / (1 - a)) }
    else if (f == "abs") v = absv(a)
    else if (f == "sigmoid") { if (-a > 700) v = 0; else v = 1 / (1 + fexp(-a)) }
    else if (f == "sign") v = (a > 0) ? 1 : ((a < 0) ? -1 : 0)
    else if (f == "floor") v = fl(a)
    else if (f == "ceil") v = -fl(-a)
    else if (f == "round") v = (a >= 0) ? fl(a + 0.5) : -fl(-a + 0.5)
    else if (f == "trunc") v = (bad(a) ? NAN : int(a))
    else if (f == "atan2") { if (a != a || b != b) v = NAN; else v = atan2(a, b) }
    else if (f == "hypot") v = fsqrt(a * a + b * b)
    else if (f == "min") v = (a < b) ? a : b
    else if (f == "max") v = (a > b) ? a : b
    else if (f == "mod") { if (b == 0) v = NAN; else v = a - b * (bad(a / b) ? NAN : int(a / b)) }
    return fin(v)
}
# ---- the table of known functions: canonical name, argument count, evaluable, has a rule, weight
function setfn(names, canon, nargs, evalable, rule, weight,   k, n, parts) {
    n = split(names, parts, " ")
    for (k = 1; k <= n; k++) fcanon[parts[k]] = canon
    fargs[canon] = nargs; fev[canon] = evalable; frule[canon] = rule; fwt[canon] = weight
}
function init(   ) {
    NAN = "+nan" + 0; PIO2 = 1.5707963267948966; LN2 = 0.6931471805599453; LN10 = 2.302585092994046
    setfn("exp", "exp", 1, 1, 1, 20); setfn("ln log", "ln", 1, 1, 1, 20); setfn("log2", "log2", 1, 1, 1, 20); setfn("log10", "log10", 1, 1, 1, 20)
    setfn("sqrt", "sqrt", 1, 1, 1, 4); setfn("cbrt", "cbrt", 1, 1, 1, 20)
    setfn("sin", "sin", 1, 1, 1, 20); setfn("cos", "cos", 1, 1, 1, 20); setfn("tan", "tan", 1, 1, 1, 20); setfn("cot", "cot", 1, 1, 1, 20)
    setfn("sec", "sec", 1, 1, 1, 20); setfn("csc", "csc", 1, 1, 1, 20)
    setfn("asin arcsin", "asin", 1, 1, 1, 20); setfn("acos arccos", "acos", 1, 1, 1, 20); setfn("atan arctan", "atan", 1, 1, 1, 20)
    setfn("sinh", "sinh", 1, 1, 1, 20); setfn("cosh", "cosh", 1, 1, 1, 20); setfn("tanh", "tanh", 1, 1, 1, 20); setfn("coth", "coth", 1, 1, 1, 20)
    setfn("sech", "sech", 1, 1, 1, 20); setfn("csch", "csch", 1, 1, 1, 20)
    setfn("asinh arsinh arcsinh", "asinh", 1, 1, 1, 20); setfn("acosh arcosh arccosh", "acosh", 1, 1, 1, 20); setfn("atanh artanh arctanh", "atanh", 1, 1, 1, 20)
    setfn("abs fabs", "abs", 1, 1, 1, 1); setfn("sigmoid sigma logistic", "sigmoid", 1, 1, 1, 24)
    setfn("sign", "sign", 1, 1, 0, 1); setfn("floor", "floor", 1, 1, 0, 1); setfn("ceil", "ceil", 1, 1, 0, 1); setfn("round", "round", 1, 1, 0, 1); setfn("trunc", "trunc", 1, 1, 0, 1)
    setfn("atan2", "atan2", 2, 1, 0, 20); setfn("hypot", "hypot", 2, 1, 0, 20); setfn("fmin min", "min", 2, 1, 0, 1); setfn("fmax max", "max", 2, 1, 0, 1); setfn("fmod", "mod", 2, 1, 0, 20)
    setfn("erf", "erf", 1, 0, 1, 60); setfn("erfc", "erfc", 1, 0, 1, 60); setfn("Gamma gamma tgamma", "gamma", 1, 0, 1, 60); setfn("lgamma", "lgamma", 1, 0, 1, 60)
    setfn("digamma psi", "digamma", 1, 0, 0, 60)
    probe[0] = 0.5; probe[1] = 1.5; probe[2] = 0.25; probe[3] = 2.5; probe[4] = 0.75; probe[5] = 3.5
    CBRT_EPS = 6.0554544523933395e-6; EPS = 2.0 ^ -52
}
# ---- lexer: tokens in tk_k (n number, a name, o operator), tk_s (text or operator code), tk_v (number value); returns the count or -1 (alphabet) or -7 (too many)
function isdig(c) { return c >= "0" && c <= "9" && length(c) == 1 }
function isalp(c) { return length(c) == 1 && ((c >= "a" && c <= "z") || (c >= "A" && c <= "Z") || c == "_") }
function lex(t,   n, i, k, c, j, ex, sgn, numtxt, mant) {
    n = length(t); i = 1; k = 0
    while (i <= n) {
        c = substr(t, i, 1)
        if (c == " ") { i++; continue }
        if (k >= 512) return -7
        if (isdig(c)) {
            j = i
            while (j <= n && isdig(substr(t, j, 1))) j++
            if (j <= n && substr(t, j, 1) == ".") {
                j++
                if (j > n || !isdig(substr(t, j, 1))) return -1
                while (j <= n && isdig(substr(t, j, 1))) j++
            }
            if (j <= n && (substr(t, j, 1) == "e" || substr(t, j, 1) == "E")) {
                ex = j + 1
                if (ex <= n && (substr(t, ex, 1) == "+" || substr(t, ex, 1) == "-")) ex++
                if (ex <= n && isdig(substr(t, ex, 1))) {
                    while (ex <= n && isdig(substr(t, ex, 1))) ex++
                    j = ex
                }
            }
            numtxt = substr(t, i, j - i)
            if (numtxt ~ /[eE][-+]?[0-9][0-9][0-9][0-9]*$/) { mant = numtxt; sub(/^[^eE]*[eE][-+]?/, "", mant); if (mant + 0 > 300) return -1 }
            tk_k[k] = "n"; tk_v[k] = numtxt + 0; tk_s[k] = numtxt; i = j; k++
        } else if (isalp(c)) {
            j = i
            while (j <= n && (isalp(substr(t, j, 1)) || isdig(substr(t, j, 1)))) j++
            while (j <= n && substr(t, j, 1) == "'") j++
            tk_k[k] = "a"; tk_s[k] = substr(t, i, j - i); i = j; k++
        } else {
            tk_k[k] = "o"
            if (c == "+") tk_s[k] = "+"
            else if (c == "-") tk_s[k] = "-"
            else if (c == "/") tk_s[k] = "/"
            else if (c == "(") tk_s[k] = "("
            else if (c == ")") tk_s[k] = ")"
            else if (c == ",") tk_s[k] = ","
            else if (c == "*") { if (substr(t, i + 1, 1) == "*") { tk_s[k] = "**"; i++ } else tk_s[k] = "*" }
            else return -1
            i++; k++
        }
    }
    return k
}
# ---- nodes: nk kind (num var e pi neg add sub mul div pow call opq), na nb children (var: na = input index), nc arity, nf function, nv value
function newn(kind, a, b, c, f, v,   i) {
    i = top; top++
    nk[i] = kind; na[i] = a; nb[i] = b; nc[i] = c; nf[i] = f; nv[i] = v
    if (top > 65536) perr = 7
    return i
}
function reset(   ) { top = 0; perr = 0; nin = 0; delete nk; delete inname; newn("num", 0, 0, 0, "", 0); newn("num", 0, 0, 0, "", 1); newn("num", 0, 0, 0, "", 2); newn("num", 0, 0, 0, "", 3) }
function iszero(i) { return nk[i] == "num" && nv[i] == 0 }
function isone(i) { return nk[i] == "num" && nv[i] == 1 }
function peek(op) { return pos < ntok && tk_k[pos] == "o" && tk_s[pos] == op }
function inputof(name,   i) {
    for (i = 0; i < nin; i++) if (inname[i] == name) return i
    if (nin >= 16) { perr = 7; return 0 }
    inname[nin] = name; nin++
    return nin - 1
}
function pexpr(   l, r) {
    l = pterm()
    while (perr == 0 && (peek("+") || peek("-"))) { if (peek("+")) { pos++; r = pterm(); l = newn("add", l, r, 0, "", 0) } else { pos++; r = pterm(); l = newn("sub", l, r, 0, "", 0) } }
    return l
}
function pterm(   l, r) {
    l = punary()
    while (perr == 0 && (peek("*") || peek("/"))) { if (peek("*")) { pos++; r = punary(); l = newn("mul", l, r, 0, "", 0) } else { pos++; r = punary(); l = newn("div", l, r, 0, "", 0) } }
    return l
}
function punary(   a) {
    if (perr != 0) return 0
    if (peek("-")) { pos++; a = punary(); return newn("neg", a, 0, 0, "", 0) }
    if (peek("+")) { pos++; return punary() }
    return ppower()
}
function ppower(   b, e) {
    b = patom()
    if (perr == 0 && peek("**")) { pos++; e = punary(); return newn("pow", b, e, 0, "", 0) }
    return b
}
function pcall(name,   x, y, args, canon, idx) {
    pos++
    x = pexpr(); y = 0; args = 1
    if (perr == 0 && peek(",")) { pos++; y = pexpr(); args = 2 }
    if (perr != 0) return 0
    if (!peek(")")) { perr = 2; return 0 }
    pos++
    if (args == 2 && name == "pow") return newn("pow", x, y, 0, "", 0)
    if (name in fcanon) {
        canon = fcanon[name]
        if (fargs[canon] != args) { perr = 2; return 0 }
        return newn("call", x, y, args, canon, 0)
    }
    idx = 0
    if (pmode == 1) idx = inputof(name)
    return newn("opq", x, y, args, idx, 0)
}
function patom(   k, name, e, idx) {
    if (perr != 0) return 0
    if (pos >= ntok) { perr = 2; return 0 }
    k = pos
    if (tk_k[k] == "n") { pos++; return newn("num", 0, 0, 0, "", tk_v[k]) }
    if (tk_k[k] == "a") {
        name = tk_s[k]; pos++
        if (peek("(")) return pcall(name)
        if (name == "e") return newn("e", 0, 0, 0, "", 0)
        if (name == "pi") return newn("pi", 0, 0, 0, "", 0)
        idx = 0
        if (pmode != 2) idx = inputof(name)
        return newn("var", idx, 0, 0, "", 0)
    }
    if (peek("(")) { pos++; e = patom_expr(); return e }
    perr = 2; return 0
}
function patom_expr(   e) {
    e = pexpr()
    if (perr == 0 && peek(")")) { pos++; return e }
    if (perr == 0) perr = 2
    return 0
}
# returns 0 and sets proot, or the reason
function parse(t, mode,   k, first) {
    k = lex(t); first = top
    if (k < 0) return -k
    if (k == 0) return 6
    ntok = k; pos = 0; perr = 0; pmode = mode
    proot = pexpr()
    if (perr == 0 && pos != ntok) perr = 2
    if (perr == 0 && top - first > 256) perr = 7
    return perr
}
# ---- derivative
function mneg(a) { if (iszero(a)) return 0; return newn("neg", a, 0, 0, "", 0) }
function madd(a, b) { if (iszero(a)) return b; if (iszero(b)) return a; return newn("add", a, b, 0, "", 0) }
function msub(a, b) { if (iszero(b)) return a; if (iszero(a)) return mneg(b); return newn("sub", a, b, 0, "", 0) }
function mmul(a, b) { if (iszero(a) || iszero(b)) return 0; if (isone(a)) return b; if (isone(b)) return a; return newn("mul", a, b, 0, "", 0) }
function mdiv(a, b) { if (iszero(a)) return 0; if (isone(b)) return a; return newn("div", a, b, 0, "", 0) }
function mpow(a, b) { return newn("pow", a, b, 0, "", 0) }
function mcall(f, a) { return newn("call", a, 0, 1, f, 0) }
function mnum(v) { return newn("num", 0, 0, 0, "", v) }
function invroot(u, kind,   sq, inner) {
    sq = mpow(u, 2)
    if (kind == 0) inner = msub(1, sq); else if (kind == 1) inner = madd(sq, 1); else inner = msub(sq, 1)
    return mdiv(1, mcall("sqrt", inner))
}
function fprime(f, u, self,   t) {
    if (f == "exp") return self
    if (f == "ln") return mdiv(1, u)
    if (f == "log2") return mdiv(1, mmul(u, mnum(LN2)))
    if (f == "log10") return mdiv(1, mmul(u, mnum(LN10)))
    if (f == "sqrt") return mdiv(1, mmul(2, self))
    if (f == "cbrt") return mdiv(1, mmul(3, mpow(self, 2)))
    if (f == "sin") return mcall("cos", u)
    if (f == "cos") return mneg(mcall("sin", u))
    if (f == "tan") return madd(1, mpow(self, 2))
    if (f == "cot") return mneg(madd(1, mpow(self, 2)))
    if (f == "sec") return mmul(self, mcall("tan", u))
    if (f == "csc") return mneg(mmul(self, mcall("cot", u)))
    if (f == "asin") return invroot(u, 0)
    if (f == "acos") return mneg(invroot(u, 0))
    if (f == "atan") return mdiv(1, madd(1, mpow(u, 2)))
    if (f == "sinh") return mcall("cosh", u)
    if (f == "cosh") return mcall("sinh", u)
    if (f == "tanh" || f == "coth") return msub(1, mpow(self, 2))
    if (f == "sech") return mneg(mmul(self, mcall("tanh", u)))
    if (f == "csch") return mneg(mmul(self, mcall("coth", u)))
    if (f == "asinh") return invroot(u, 1)
    if (f == "acosh") return invroot(u, 2)
    if (f == "atanh") return mdiv(1, msub(1, mpow(u, 2)))
    if (f == "abs") return mcall("sign", u)
    if (f == "sigmoid") return mmul(self, msub(1, self))
    if (f == "erf" || f == "erfc") {
        t = mmul(mnum(1.1283791670955126), mcall("exp", mneg(mpow(u, 2))))
        if (f == "erfc") return mneg(t)
        return t
    }
    if (f == "gamma") return mmul(self, mcall("digamma", u))
    if (f == "lgamma") return mcall("digamma", u)
    return 0
}
function dpower(i, da, db,   a, b) {
    a = na[i]; b = nb[i]
    if (nk[b] == "num") return mmul(mmul(b, mpow(a, mnum(nv[b] - 1))), da)
    if (iszero(db)) return mmul(mmul(b, mpow(a, msub(b, 1))), da)
    if (iszero(da)) { if (nk[a] == "e") return mmul(i, db); return mmul(mmul(i, mcall("ln", a)), db) }
    return mmul(i, madd(mmul(db, mcall("ln", a)), mdiv(mmul(b, da), a)))
}
function dnode(i, primary,   k, a, b, da, db, fp) {
    k = nk[i]; a = na[i]; b = nb[i]
    if (k == "num" || k == "e" || k == "pi") return 0
    if (k == "var") return (a == primary) ? 1 : 0
    da = dd[a]
    if (k == "neg") return mneg(da)
    if (k == "call" || k == "opq") {
        if (k == "call") fp = fprime(nf[i], a, i); else fp = newn("opq", a, 0, 1, nf[i] + 1048576, 0)
        return mmul(fp, da)
    }
    db = dd[b]
    if (k == "add") return madd(da, db)
    if (k == "sub") return msub(da, db)
    if (k == "mul") return madd(mmul(da, b), mmul(a, db))
    if (k == "div") return mdiv(msub(mmul(da, b), mmul(a, db)), mpow(b, 2))
    return dpower(i, da, db)
}
function diffall(first, last, root, primary,   i) {
    for (i = first; i < last; i++) dd[i] = dnode(i, primary)
    return dd[root]
}
function rulemissing(first, last,   i) {
    for (i = first; i < last; i++) {
        if (nk[i] == "call" && !frule[nf[i]]) return 1
        if (nk[i] == "opq" && nc[i] == 2) return 1
    }
    return 0
}
# ---- measure: ops mem depth special over the nodes reachable from the roots (a list in rts[0..nr-1])
function weight(i,   k) {
    k = nk[i]
    if (k == "neg" || k == "add" || k == "sub" || k == "mul") return 1
    if (k == "div") return 4
    if (k == "pow") return (nk[nb[i]] == "num") ? 4 : 24
    if (k == "call") return fwt[nf[i]]
    return 0
}
function reach(i,   k) {
    if (i in seen) return
    seen[i] = 1
    k = nk[i]
    if (k == "neg") reach(na[i])
    else if (k == "add" || k == "sub" || k == "mul" || k == "div" || k == "pow") { reach(na[i]); reach(nb[i]) }
    else if (k == "call" || k == "opq") { reach(na[i]); if (nc[i] == 2) reach(nb[i]) }
}
function measure(nr,   i, k, d, e, idx, mx) {
    delete seen; delete dep
    for (i = 0; i < nr; i++) reach(rts[i])
    mops = 0; mmem = 0; mdepth = 0; mspecial = 0
    for (idx = 0; idx < top; idx++) {
        if (!(idx in seen)) continue
        k = nk[idx]; d = 0
        if (k == "neg" || k == "call" || k == "opq") d = dep[na[idx]]
        if (k == "add" || k == "sub" || k == "mul" || k == "div" || k == "pow") { d = dep[na[idx]]; e = dep[nb[idx]]; if (e > d) d = e }
        if ((k == "call" || k == "opq") && nc[idx] == 2) { e = dep[nb[idx]]; if (e > d) d = e }
        dep[idx] = d + 1
        if (d + 1 > mdepth) mdepth = d + 1
        mops += weight(idx)
        if (k != "num" && k != "var" && k != "e" && k != "pi") mmem++
        if (k == "call" && !fev[nf[idx]] && fwt[nf[idx]] == 60) mspecial = 1
    }
}
# ---- evaluation of node i at p (primary input shifted by delta), memoised per call of evalroot
function ev(i, p, primary, delta,   k, a, b, v) {
    if (i in evm) return evm[i]
    k = nk[i]
    if (k == "num") v = nv[i]
    else if (k == "e") v = 2.718281828459045
    else if (k == "pi") v = 3.141592653589793
    else if (k == "var") v = (na[i] == primary) ? p + delta : p
    else if (k == "opq") v = NAN
    else {
        a = ev(na[i], p, primary, delta)
        if (k == "neg") v = -a
        else if (k == "call") { b = 0; if (nc[i] == 2) b = ev(nb[i], p, primary, delta); v = fcall(nf[i], a, b) }
        else {
            b = ev(nb[i], p, primary, delta)
            if (k == "add") v = a + b
            else if (k == "sub") v = a - b
            else if (k == "mul") v = a * b
            else if (k == "div") v = fdiv(a, b)
            else v = fpow(a, b)
        }
    }
    v = fin(v)
    evm[i] = v
    return v
}
function evalroot(root, p, primary, delta) { delete evm; return ev(root, p, primary, delta) }
function central(root, primary, k,   p, m, h, fp, fm, gp, gm, d1, d2, e) {
    p = probe[k]; m = (p > 1) ? p : 1; h = CBRT_EPS * m
    fp = evalroot(root, p, primary, h); fm = evalroot(root, p, primary, -h)
    gp = evalroot(root, p, primary, 2 * h); gm = evalroot(root, p, primary, -2 * h)
    if (bad(fp) || bad(fm) || bad(gp) || bad(gm)) return 0
    d1 = (fp - fm) / (2 * h); d2 = (gp - gm) / (4 * h)
    e = absv(d2 - d1) / 3 + EPS * (absv(fp) + absv(fm)) / (2 * h)
    if (bad(d1) || bad(e)) return 0
    fdh = h; fdv = d1; fdb = e
    return 1
}
# ---- the classification of one row
function ruleof(root,   k) {
    k = nk[root]
    if (k == "num" || k == "e" || k == "pi") return 1
    if (k == "var") return 2
    if (k == "neg" || k == "add" || k == "sub") return 3
    if (k == "mul") return 4
    if (k == "div") return 5
    if (k == "pow") return 6
    if (k == "opq") return 9
    if (nc[root] == 1 && nk[na[root]] == "var") return 8
    return 7
}
function costclass(special, ops) { if (special) return 2; if (ops <= 4) return 0; return 1 }
function tiersym(cost, ops) { return (cost <= 1 && ops <= 64) ? 0 : 2 }
function primaryidx(   i) { for (i = 0; i < nin; i++) if (inname[i] == "x") return i; return 0 }
function allevaluable(first, last,   i) {
    for (i = first; i < last; i++) { if (nk[i] == "opq") return 0; if (nk[i] == "call" && !fev[nf[i]]) return 0 }
    return 1
}
function varmask(first, last,   i, m) { m = 0; for (i = first; i < last; i++) if (nk[i] == "var") m = m + 2 ^ na[i]; return m }
function classify(isrule, tag, ex, dv,   st, first, last, root, k, ok, primary, i, nr, aff, dparse, droot, a, b, n, symroot, state, tol) {
    R_method = 0; R_jac = 255; R_nin = 0; R_nout = 0; R_rule = 0; R_cost = 255; R_tier = (tag == 4) ? 4 : ((tag >= 1 && tag <= 3) ? 2 : 5)
    R_primary = 255; R_aff = 0; R_ops = 0; R_mem = 0; R_depth = 0; R_flags = 0; R_reason = 0; R_fd = 0
    reset()
    if (isrule) {
        st = parse(dv, 1)
        if (st != 0) { R_reason = (st == 6 || st == 7) ? st : 5; return }
        rts[0] = proot; measure(1)
        R_method = 1; R_jac = 0; R_nin = nin; R_nout = 1; R_rule = 10
        R_aff = 2 ^ nin - 1; R_ops = mops; R_mem = mmem; R_depth = mdepth
        R_cost = costclass(mspecial, mops); R_tier = tiersym(R_cost, mops)
        return
    }
    st = parse(ex, 0)
    if (st != 0) { R_reason = st; return }
    root = proot; first = 4; last = top; n = nin; primary = primaryidx()
    if (rulemissing(first, last)) {
        if (n == 0 || !allevaluable(first, last)) { R_reason = 3; return }
        ok = 0
        for (k = 0; k < 6 && !ok; k++) { ok = central(root, primary, k); if (!ok) ; else break }
        if (!ok) { R_reason = 4; return }
        rts[0] = root; measure(1)
        R_method = 2; R_jac = 9; R_nin = n; R_nout = 1; R_rule = ruleof(root); R_cost = 4; R_tier = 2; R_primary = primary
        R_aff = varmask(first, last); R_ops = 2 * mops + 6; R_mem = mmem; R_depth = mdepth + 2; R_flags = 4; R_fd = 1; R_fdp = k
        return
    }
    nr = 0; aff = 0
    for (i = 0; i < n; i++) {
        partial[i] = diffall(first, last, root, i)
        if (!iszero(partial[i])) { aff = aff + 2 ^ i; rts[nr] = partial[i]; nr++ }
    }
    if (perr != 0) { R_reason = 7; return }
    measure(nr)
    R_method = 1; R_nin = n; R_nout = 1; R_rule = ruleof(root); R_jac = (n >= 2) ? 3 : 1
    R_aff = aff; R_ops = mops; R_mem = mmem; R_depth = mdepth; R_cost = costclass(mspecial, mops); R_tier = tiersym(R_cost, mops)
    if (n >= 1) {
        R_primary = primary; symroot = partial[primary]; state = 0
        dparse = parse(dv, 2)
        if (dparse == 0) {
            droot = proot
            for (k = 0; k < 6; k++) {
                a = evalroot(symroot, probe[k], primary, 0); b = evalroot(droot, probe[k], primary, 0)
                if (!bad(a) && !bad(b)) { tol = (1 + absv(b)) / 1000000; state = (absv(a - b) <= tol) ? 1 : 2; break }
            }
        }
        R_flags = state
    }
}
function scaled(v, scale,   a, n, s) {
    a = absv(v)
    if (a >= 1e12) return "big"
    n = int(a * scale + 0.5)
    s = (v < 0 && n > 0) ? "-" : ""
    return s n
}
# ---- csv: one record per line, the first line is the header
function splitcsv(line, c,   col, rest, i, cell) {
    col = 0; rest = line
    while (1) {
        col++
        if (substr(rest, 1, 1) == "\"") {
            match(rest, /^"([^"]|"")*"/)
            cell = substr(rest, 2, RLENGTH - 2); gsub(/""/, "\"", cell)
            rest = substr(rest, RLENGTH + 1)
        } else {
            i = index(rest, ",")
            if (i == 0) { cell = rest; rest = "" } else { cell = substr(rest, 1, i - 1); rest = substr(rest, i) }
        }
        c[col] = cell
        if (substr(rest, 1, 1) != ",") break
        rest = substr(rest, 2)
    }
    return col
}
BEGIN { init(); nrows = 0; nnum = 0; sym = 0; num = 0; nna = 0; agree = 0 }
NR == 1 { next }
substr($0, 1, 2) == "0x" {
    splitcsv($0, cell)
    tagtxt = cell[42]; tag = 255
    if (tagtxt == "") tag = 0
    else if (match(tagtxt, /^#exact( |$)/)) tag = 1
    else if (match(tagtxt, /^#approx( |$)/)) tag = 2
    else if (match(tagtxt, /^#lookup( |$)/)) tag = 3
    else if (match(tagtxt, /^#numeric( |$)/)) tag = 4
    classify(cell[15] == "Rule", tag, cell[16], cell[17])
    r = nrows; nrows++
    pno[r] = cell[9]; cno[r] = cell[11]; gno[r] = cell[13]
    mm[r] = R_method; mj[r] = R_jac; mc[r] = R_cost
    if (R_method == 1) { sym++; if (R_flags % 4 == 1) agree++ }
    if (R_method == 2) num++
    if (R_method == 0) nna++
    printf "row\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%d\n", r, R_method, R_jac, R_nin, R_nout, R_rule, R_cost, R_tier, R_primary, R_aff, R_ops, R_mem, R_depth, R_flags, R_reason
    if (R_fd) { nrow_fd[nnum] = r; fdp[nnum] = R_fdp; fdvv[nnum] = fdv; fdbb[nnum] = fdb; nnum++ }
}
END {
    for (i = 0; i < nnum; i++) printf "num\t%d\t%d\t%s\t%s\n", nrow_fd[i], fdp[i], scaled(fdvv[i], 1000000), scaled(fdbb[i], 1000000000000)
    # tree: parts, chapters, groups in order of first appearance (branch ids level by level)
    np = 0; nc2 = 0; ng = 0
    for (r = 0; r < nrows; r++) {
        newp = (r == 0 || pno[r] != pno[r - 1]); newc = (r == 0 || cno[r] != cno[r - 1]); newg = (r == 0 || gno[r] != gno[r - 1])
        if (newp) { plo[np] = r; np++ }
        if (newc) { clo[nc2] = r; nc2++ }
        if (newg) { glo[ng] = r; ng++ }
    }
    nbr = 1 + np + nc2 + ng
    for (b = 0; b < nbr; b++) {
        if (b == 0) { lo = 0; hi = nrows }
        else if (b <= np) { lo = plo[b - 1]; hi = (b < np) ? plo[b] : nrows }
        else if (b <= np + nc2) { k = b - 1 - np; lo = clo[k]; hi = (k + 1 < nc2) ? clo[k + 1] : nrows }
        else { k = b - 1 - np - nc2; lo = glo[k]; hi = (k + 1 < ng) ? glo[k + 1] : nrows }
        delete jc; best = 255; bestn = 0; known = -1; s = 0; nm = 0
        for (r = lo; r < hi; r++) {
            if (mj[r] < 12) jc[mj[r]]++
            if (mc[r] != 255 && mc[r] > known) known = mc[r]
            if (mm[r] == 1) s++
            if (mm[r] == 2) nm++
        }
        for (j = 0; j < 12; j++) if (jc[j] > bestn) { bestn = jc[j]; best = j }
        cost = (known < 0) ? 4 : known
        comp = (2 * s >= hi - lo) ? 0 : ((s + nm > 0) ? 1 : 2)
        tier = (cost <= 1) ? 0 : ((cost <= 3) ? 2 : 4)
        printf "branch\t%d\t%d\t%d\t%d\t%d\n", b, best, cost, comp, tier
    }
    printf "counts\t%d\t%d\t%d\t%d\n", sym, num, nna, agree
}
