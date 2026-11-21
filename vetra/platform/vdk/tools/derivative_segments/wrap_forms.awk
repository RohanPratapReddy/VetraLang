# wrap_forms.awk : turns each input line (one segment text) into one convertible unit; units are separated by a line "#form_break".
# A segment that has no usable shape (bare library call without assignment, vector loop, array operands) becomes the unit "$skip_unit;", which the front end refuses,
# so the output always has exactly one unit per input line.
# Rules: a leading $fn definition is kept as it is (also its parameters); the remaining statements become the body of "form_main" over float64 parameters (the free names);
# "float64 t <- E" becomes "$var: float64 t <- E"; a first assignment to an undeclared name becomes a $var declaration; the last statement "y <- E" or "dy <- E" becomes "$ret E".
function depth_end(s,    i, d, n, c, started) {
    n = length(s); d = 0; started = 0
    for (i = 1; i <= n; i++) { c = substr(s, i, 1); if (c == "{") { d++; started = 1 } else if (c == "}") { d--; if (started && d == 0) return i } }
    return 0
}
function declared(n) { return (n in DEC) }
function body(rest, params,    k, st, parts, np, i, s, out, name, expr, ids, nid, t, p, w, plist, c) {
    delete DEC
    np = split(params, plist, ",")
    for (i = 1; i <= np; i++) { p = plist[i]; sub(/^[ \t]+/, "", p); n2 = split(p, w, " "); if (n2 >= 1) DEC[w[n2]] = 1 }
    np = split(rest, parts, ";")
    k = 0; for (i = 1; i <= np; i++) { s = parts[i]; sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); if (s != "") ST[++k] = s }
    if (k == 0) return ""
    out = ""; extra = ""
    # names assigned before use are locals
    for (i = 1; i <= k; i++) {
        s = ST[i]
        if (i == k && s ~ /^d?y <- /) continue   # the result name is a local only when an earlier statement assigns it
        if (s ~ /^(float64|int64) [A-Za-z_][A-Za-z0-9_]* <- /) { nm = s; sub(/^(float64|int64) /, "", nm); sub(/ <-.*$/, "", nm); LOC[nm] = 1 }
        else if (s ~ /^[A-Za-z_][A-Za-z0-9_]* <- /) { nm = s; sub(/ <-.*$/, "", nm); LOC[nm] = 1 }
    }
    for (i = 1; i <= k; i++) {
        s = ST[i]
        if (s !~ /<-/) return "#skip"
        if (i == k) {
            if (s !~ /^d?y <- /) return "#skip"
            expr = s; sub(/^d?y <- /, "", expr); out = out " $ret " expr ";"
        } else if (s ~ /^(float64|int64) [A-Za-z_][A-Za-z0-9_]* <- /) { out = out " $var: " s ";"; nm = s; sub(/^(float64|int64) /, "", nm); sub(/ <-.*$/, "", nm); DEC[nm] = 1 }
        else {
            nm = s; sub(/ <-.*$/, "", nm)
            if (nm in DEC) out = out " " s ";"
            else { out = out " $var: float64 " s ";"; DEC[nm] = 1 }
        }
    }
    return out
}
function normdefn(defn,    h, inner, pm, parts, np, i, s, out, nm, plist, k, w, n2, p) {   # $var declarations inside a $fn definition
    h = index(defn, "{"); inner = substr(defn, h + 1, length(defn) - h - 1)
    pm = defn; sub(/^\$fn:"[^"]*"\(/, "", pm); sub(/\) -> float64 \{.*$/, "", pm)
    delete NDEC; np = split(pm, plist, ",")
    for (i = 1; i <= np; i++) { p = plist[i]; sub(/^[ \t]+/, "", p); n2 = split(p, w, " "); if (n2 >= 1) NDEC[w[n2]] = 1 }
    np = split(inner, parts, ";"); out = ""
    for (i = 1; i <= np; i++) {
        s = parts[i]; sub(/^[ \t]+/, "", s); if (s == "") continue
        if (s ~ /^(float64|int64) [A-Za-z_][A-Za-z0-9_]* <- /) { nm = s; sub(/^(float64|int64) /, "", nm); sub(/ <-.*$/, "", nm); NDEC[nm] = 1; s = "$var: " s }
        else if (s ~ /^[A-Za-z_][A-Za-z0-9_]* <- /) { nm = s; sub(/ <-.*$/, "", nm); if (!(nm in NDEC)) { NDEC[nm] = 1; s = "$var: float64 " s } }
        out = out " " s ";"
    }
    return substr(defn, 1, h) out " }"
}
function freeparams(txt,    t, w, n, p, plist, seen, i, c, j, nx) {
    # identifiers that are not declared locals, not called, not constants
    p = ""; delete SEEN
    t = txt
    while (match(t, /[A-Za-z_][A-Za-z0-9_]*/)) {
        w = substr(t, RSTART, RLENGTH); nx = substr(t, RSTART + RLENGTH, 1)
        t = substr(t, RSTART + RLENGTH)
        if (nx == "(" || w == "float64" || w == "int64" || w == "ret" || w == "var" || w == "e" || w == "pi") continue
        if (w in LOC || w in SEEN) continue
        SEEN[w] = 1; p = p (p != "" ? ", " : "") "float64 " w
    }
    return p
}
{
    f = $0; delete LOC; delete DEC
    prefix = ""
    # leading pack definitions (superposition_rule, multivariate_product_rule, chain_rule of the conventions, section 30.7) are kept as they are
    while (f ~ /^\$fn: ?"[a-z_]*_rule"\(\$(var|callable) \*/) {
        e = depth_end(f); if (e == 0) break
        prefix = prefix (prefix != "" ? "\n" : "") substr(f, 1, e)
        f = substr(f, e + 1); sub(/^[ \t]*;[ \t]*/, "", f)
    }
    unit = ""
    if (f ~ /[\[{]/ && f !~ /^\$fn:/) unit = "$skip_unit;"
    else if (f ~ /^\$fn:/) {
        e = depth_end(f)
        if (e == 0) unit = "$skip_unit;"
        else {
            defn = normdefn(substr(f, 1, e)); rest = substr(f, e + 1); sub(/^[ \t]*;[ \t]*/, "", rest)
            pm = defn; sub(/^\$fn:"[^"]*"\(/, "", pm); sub(/\) -> float64 \{.*$/, "", pm)
            b = body(rest, pm)
            if (b == "" || b == "#skip") unit = "$skip_unit;"
            else unit = defn "\n$fn:\"form_main\"(" pm ") -> float64 {" b " }"
        }
    } else {
        # collect locals first by a dry body() over empty params, then free names
        b0 = body(f, "")
        if (b0 == "" || b0 == "#skip") unit = "$skip_unit;"
        else {
            pm = freeparams(b0)
            b = body(f, pm)
            unit = "$fn:\"form_main\"(" pm ") -> float64 {" b " }"
        }
    }
    if (prefix != "" && unit != "$skip_unit;") unit = prefix "\n" unit
    print unit
    print "#form_break"
}
