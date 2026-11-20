# subst_consts.awk : replaces ALL-CAPS constant names by their values from a constants table (POSIX awk; gawk and mawk).
#
# Why: Vetra-0 has no constant declarations. Part files of the bootstrap compiler use ALL-CAPS words (TK_IDENT, SL_ARGC, ...)
# and this tool substitutes them textually, line for line, so diagnostics of the primitive compiler keep the part's line numbers.
#
# Usage:  awk -f subst_consts.awk -v table=<constants file> [-v allow=<extra allow-list file>] <input files...>
# Output: the input with every known constant replaced (stdout). Errors go to stderr as "<file>:<line>: <message>"; the exit
#         status is 1 if any error was reported (the output must then be discarded), else 0.
#
# Constants table format (one entry per line; blank lines and lines starting with '#' are ignored):
#   NAME VALUE [# comment]        NAME is an ALL-CAPS word  [A-Z][A-Z0-9_]+  (at least two characters)
#   @group GROUP                  starts a group: the values of all following entries must be pairwise distinct
#   @end                          closes the current group
#   @allow WORD                   WORD may appear in sources although it is not a constant (documented allow-list entry)
# VALUE is a constant expression over: decimal (1_000 allowed), hex 0x.., binary 0b.., char 'A' (escapes \n \t \r \0 \\ \' \" \xHH),
# earlier constants, parentheses, unary minus and the operators, from loosest to tightest binding:
#   |        bit or            &        bit and (both on non-negative values)
#   <&s >&s  shift left/right   (the Vetra spelling)
#   + -      add, subtract
#   *        multiply
# A VALUE that is a single literal (or a bare reference to an earlier constant) is substituted verbatim (a hex literal stays hex,
# a char becomes its decimal code); anything else is evaluated (exact below 2^53) and substituted as a decimal, negative results
# as "(-N)". Operands of an expression must be exact (below 2^53); a larger literal can only stand alone as a whole VALUE.
#
# What is rewritten: every maximal identifier-like word in code, not preceded by a digit, that looks like a constant. Skipped:
# string literals "...", '#' comments to end of line, block comments /? ... ?/ (which may span lines), number literals.
# An ALL-CAPS word that is neither in the table nor allowed is an error ("unknown constant"). The built-in allow-list is empty;
# entries come from '@allow' lines and from the optional allow file (one word per line, '#' comments).

function err(msg) {
    print FILENAME ":" FNR ": " msg > "/dev/stderr"
    nerr++
}
function terr(lineno, msg) {
    print table ":" lineno ": " msg > "/dev/stderr"
    nerr++
}
function pow2(n,   r, i) { r = 1; for (i = 0; i < n; i++) r *= 2; return r }
function fmt(v) { return sprintf("%.0f", v) }

# bit operation on non-negative integers below 2^53 (mode "|" or "&")
function bitop(a, b, mode,   r, p, i, x, y) {
    r = 0; p = 1
    for (i = 0; i < 53; i++) {
        x = a % 2; y = b % 2
        if ((mode == "|" && (x || y)) || (mode == "&" && (x && y))) r += p
        a = (a - x) / 2; b = (b - y) / 2; p *= 2
    }
    return r
}

# ---- expression parser over the string `ex` with cursor `ep`; sets xerr on failure; results in xv (value) and xexact (0/1)
function xskip() { while (substr(ex, ep, 1) == " " || substr(ex, ep, 1) == "\t") ep++ }
function xbitor(   v, w) {
    v = xbitand()
    while (!xerr) {
        xskip()
        if (substr(ex, ep, 1) == "|") {
            ep++; w = xbitand()
            if (xerr) return 0
            if (v < 0 || w < 0) { xerr = "bit operation on a negative value"; return 0 }
            v = bitop(v, w, "|")
        } else break
    }
    return v
}
function xbitand(   v, w) {
    v = xshift()
    while (!xerr) {
        xskip()
        if (substr(ex, ep, 1) == "&") {
            ep++; w = xshift()
            if (xerr) return 0
            if (v < 0 || w < 0) { xerr = "bit operation on a negative value"; return 0 }
            v = bitop(v, w, "&")
        } else break
    }
    return v
}
function xshift(   v, w, t) {
    v = xadd()
    while (!xerr) {
        xskip()
        t = substr(ex, ep, 3)
        if (t == "<&s" || t == ">&s") {
            ep += 3; w = xadd()
            if (xerr) return 0
            if (w < 0 || w > 62) { xerr = "shift count out of range"; return 0 }
            if (t == "<&s") v = v * pow2(w); else v = int(v / pow2(w))
            if (v > 9007199254740992 || v < -9007199254740992) { xerr = "constant expression overflows 2^53"; return 0 }
        } else break
    }
    return v
}
function xadd(   v, w, c) {
    v = xmul()
    while (!xerr) {
        xskip()
        c = substr(ex, ep, 1)
        if (c == "+" || c == "-") {
            ep++; w = xmul()
            if (xerr) return 0
            if (c == "+") v += w; else v -= w
            if (v > 9007199254740992 || v < -9007199254740992) { xerr = "constant expression overflows 2^53"; return 0 }
        } else break
    }
    return v
}
function xmul(   v, w) {
    v = xunary()
    while (!xerr) {
        xskip()
        if (substr(ex, ep, 1) == "*") {
            ep++; w = xunary()
            if (xerr) return 0
            v *= w
            if (v > 9007199254740992 || v < -9007199254740992) { xerr = "constant expression overflows 2^53"; return 0 }
        } else break
    }
    return v
}
function xunary(   c, v) {
    xskip()
    c = substr(ex, ep, 1)
    if (c == "-") { ep++; v = xunary(); return -v }
    if (c == "(") {
        ep++; v = xbitor(); xskip()
        if (substr(ex, ep, 1) != ")") { if (!xerr) xerr = "missing ')'"; return 0 }
        ep++; return v
    }
    return xatom()
}
function hexval(ch) { return index("0123456789abcdef", tolower(ch)) - 1 }
function xatom(   c, w, s, v, d, i, ch, nx, n) {
    c = substr(ex, ep, 1)
    if (c == "'") {                                   # char literal
        ch = substr(ex, ep + 1, 1)
        if (ch == "\\") {
            nx = substr(ex, ep + 2, 1)
            if (nx == "n") { v = 10; n = 4 } else if (nx == "t") { v = 9; n = 4 } else if (nx == "r") { v = 13; n = 4 }
            else if (nx == "0") { v = 0; n = 4 } else if (nx == "\\") { v = 92; n = 4 } else if (nx == "'") { v = 39; n = 4 }
            else if (nx == "\"") { v = 34; n = 4 }
            else if (nx == "x" && hexval(substr(ex, ep + 3, 1)) >= 0 && hexval(substr(ex, ep + 4, 1)) >= 0) {
                v = hexval(substr(ex, ep + 3, 1)) * 16 + hexval(substr(ex, ep + 4, 1)); n = 6
            } else { xerr = "bad escape in char literal"; return 0 }
            if (substr(ex, ep + n - 1, 1) != "'") { xerr = "unterminated char literal"; return 0 }
            ep += n; xlit++; return v
        }
        if (ch == "" || ch == "'" || substr(ex, ep + 2, 1) != "'") { xerr = "bad char literal"; return 0 }
        ep += 3; xlit++
        return ord[ch] + 0
    }
    if (c ~ /[0-9]/) {                                  # number
        w = ""
        while (substr(ex, ep, 1) ~ /[0-9A-Za-z_]/) { w = w substr(ex, ep, 1); ep++ }
        if (w ~ /_$/ || w ~ /__/) { xerr = "bad number '" w "'"; return 0 }
        gsub(/_/, "", w)
        xlit++
        if (w ~ /^[0-9]+$/) { v = w + 0; if (v > 9007199254740992) xbig = 1; return v }
        if (w ~ /^0x[0-9A-Fa-f]+$/) {
            v = 0
            for (i = 3; i <= length(w); i++) v = v * 16 + hexval(substr(w, i, 1))
            if (v > 9007199254740992) xbig = 1
            return v
        }
        if (w ~ /^0b[01]+$/) {
            v = 0
            for (i = 3; i <= length(w); i++) v = v * 2 + substr(w, i, 1)
            if (v > 9007199254740992) xbig = 1
            return v
        }
        xerr = "bad number '" w "'"; return 0
    }
    if (c ~ /[A-Z]/) {                                  # constant reference
        w = ""
        while (substr(ex, ep, 1) ~ /[A-Z0-9_]/) { w = w substr(ex, ep, 1); ep++ }
        if (!(w in cval)) { xerr = "unknown constant '" w "' in expression"; return 0 }
        if (!cexact[w]) { xerr = "constant '" w "' is too large (2^53 or more) for an expression"; return 0 }
        xref++; xrefemit = cemit[w]
        return cval[w]
    }
    xerr = (c == "" ? "unexpected end of expression" : "unexpected '" c "' in expression")
    return 0
}

# evaluates expression text; returns 1 and sets rv/remit/rexact on success
function evaluate(text, lineno,   v) {
    ex = text; ep = 1; xerr = ""; xlit = 0; xref = 0; xbig = 0; xrefemit = ""
    v = xbitor()
    xskip()
    if (!xerr && ep <= length(ex)) xerr = "unexpected '" substr(ex, ep, 1) "' in expression"
    if (xerr) { terr(lineno, xerr); return 0 }
    # a single literal or bare reference keeps its text
    rv = v; rexact = !xbig
    if (xlit + xref == 1 && single(text)) {
        remit = (xref == 1) ? xrefemit : litemit(text)
    } else {
        if (xbig) { terr(lineno, "operand of an expression is 2^53 or more"); return 0 }
        remit = (v < 0) ? "(-" fmt(-v) ")" : fmt(v)
    }
    return 1
}
# true when text is exactly one atom (possibly surrounded by blanks, no operators/parens)
function single(text,   t) {
    t = text; gsub(/^[ \t]+|[ \t]+$/, "", t)
    if (t ~ /^'.'$/ || t ~ /^'\\.'$/ || t ~ /^'\\x[0-9A-Fa-f][0-9A-Fa-f]'$/) return 1
    return (t ~ /^[0-9][0-9A-Za-z_]*$/ || t ~ /^[A-Z][A-Z0-9_]*$/)
}
function litemit(text,   t) {
    t = text; gsub(/^[ \t]+|[ \t]+$/, "", t)
    if (t ~ /^'/) return fmt(rv)
    return t
}

function isconstlike(w) { return (length(w) >= 2 && w ~ /^[A-Z][A-Z0-9_]*$/) }

# strips a trailing '#' comment from a table value (a '#' inside a char literal is kept)
function strip_comment(s,   i, c, inq) {
    inq = 0
    for (i = 1; i <= length(s); i++) {
        c = substr(s, i, 1)
        if (c == "'" ) {
            if (inq) inq = 0
            else if (substr(s, i + 2, 1) == "'" || substr(s, i + 1, 1) == "\\") inq = 1
        } else if (c == "\\" && inq) i++
        else if (c == "#" && !inq) return substr(s, 1, i - 1)
    }
    return s
}

function load_table(   line, lineno, name, rest, f, nf, grp, k, key, ok) {
    lineno = 0; grp = ""
    if (table == "") { print "subst_consts: -v table=FILE is required" > "/dev/stderr"; nerr++; return }
    if ((getline line < table) < 0) { print "subst_consts: cannot read table " table > "/dev/stderr"; nerr++; return }
    do {
        lineno++
        sub(/\r$/, "", line)
        if (line ~ /^[ \t]*(#.*)?$/) continue
        if (line ~ /^@group[ \t]/) {
            nf = split(line, f, /[ \t]+/)
            if (nf != 2) { terr(lineno, "@group takes one name"); continue }
            grp = f[2]; continue
        }
        if (line ~ /^@end[ \t]*$/) { grp = ""; continue }
        if (line ~ /^@allow[ \t]/) {
            nf = split(line, f, /[ \t]+/)
            if (nf < 2) { terr(lineno, "@allow takes a word"); continue }
            allowed[f[2]] = 1; continue
        }
        if (line ~ /^@/) { terr(lineno, "unknown directive"); continue }
        if (match(line, /^[A-Z][A-Z0-9_]+/) == 0 || (substr(line, RLENGTH + 1, 1) != " " && substr(line, RLENGTH + 1, 1) != "\t")) {
            terr(lineno, "expected 'NAME VALUE' with an ALL-CAPS NAME of at least two characters"); continue
        }
        name = substr(line, 1, RLENGTH)
        rest = strip_comment(substr(line, RLENGTH + 1))
        if (name in cval) { terr(lineno, "duplicate constant " name " (first defined at line " cline[name] ")"); continue }
        if (rest ~ /^[ \t]*$/) { terr(lineno, "constant " name " has no value"); continue }
        if (!evaluate(rest, lineno)) continue
        cval[name] = rv; cexact[name] = rexact; cemit[name] = remit; cline[name] = lineno; ncons++
        if (grp != "") {
            key = grp SUBSEP (rexact ? fmt(rv) : remit)
            if (key in gseen) terr(lineno, "constant " name " repeats the value of " gseen[key] " in group " grp)
            else gseen[key] = name
        }
    } while ((getline line < table) > 0)
    close(table)
}
function load_allow(   w) {
    if (allow == "") return
    if ((getline w < allow) < 0) { print "subst_consts: cannot read allow file " allow > "/dev/stderr"; nerr++; return }
    do {
        sub(/#.*/, "", w); gsub(/[ \t\r]/, "", w)
        if (w != "") allowed[w] = 1
    } while ((getline w < allow) > 0)
    close(allow)
}

BEGIN {
    for (i = 0; i < 256; i++) ord[sprintf("%c", i)] = i
    load_table()
    load_allow()
    inblock = 0
}

{
    line = $0
    n = length(line); i = 1; out = ""
    while (i <= n) {
        c = substr(line, i, 1)
        two = substr(line, i, 2)
        if (inblock) {
            if (two == "?/") { out = out two; i += 2; inblock = 0 } else { out = out c; i++ }
            continue
        }
        if (c == "#") { out = out substr(line, i); break }
        if (two == "/?") { out = out two; i += 2; inblock = 1; blockline = FNR; blockfile = FILENAME; continue }
        if (c == "\"") {
            j = i + 1
            while (j <= n) {
                d = substr(line, j, 1)
                if (d == "\\") { j += 2; continue }
                if (d == "\"") break
                j++
            }
            out = out substr(line, i, j - i + 1); i = j + 1
            continue
        }
        if (c ~ /[A-Za-z0-9_]/) {
            j = i
            while (j <= n && substr(line, j, 1) ~ /[A-Za-z0-9_]/) j++
            w = substr(line, i, j - i)
            if (c !~ /[0-9]/ && isconstlike(w)) {
                if (w in cval) out = out cemit[w]
                else if (w in allowed) out = out w
                else { err("unknown constant " w); out = out w }
            } else out = out w
            i = j
            continue
        }
        out = out c; i++
    }
    print out
}

END {
    if (inblock) { print blockfile ":" blockline ": unterminated block comment" > "/dev/stderr"; nerr++ }
    exit (nerr > 0 ? 1 : 0)
}
