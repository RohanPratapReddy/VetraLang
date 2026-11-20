# struct_values.awk : writes the cases of the category struct_values (language level 1c, feature structvalues) from a table of compact case
# specifications: for each case NAME.vtra (the value-struct program), NAME.twin.vtra (the same behaviour in the primitive language: every struct
# local is a region of one buffer, a field is read and written with load_u8, load_i64 or byte helpers at the offset of an awk model of the natural
# layout, a struct copy is a byte loop). The expected output and exit status come from running the twin with the primitive compiler (twin_outputs.sh),
# so the compiler under test is never involved.
# Variables: OUT (directory), SPECS (the file of specification lines). A line:
#     name | S1{a:int64,b:uint8};S2{x:S1,y:uint16} | stmt ; stmt ; ... | ret EXPRESSION
# Types of a field: int64 uint64 uint8 uint16 uint32 int32 (values stay small and non-negative), a struct name, Arr[T:n] with T a scalar.
# Statements: "d S s" zero filled local, "da S n a" an array of n structs, "s.f.g=EXPR" store (a narrow target receives (EXPR) as T), "t=s" whole
# struct copy (paths of equal struct type), "i S t=s" declaration initialised by copy, "r p=s" typed pointer to a struct local or element (p.f paths and
# *p work like the target's), "*p=s" and "t=*p" copies through the pointer. Expressions: integers, paths (a narrow field is read as (path as int64)),
# sizeof:S, + - * and parentheses, all separated by spaces. The result is  (EXPRESSION) % 251.
function ssz(t,   n, e, s) {
    if (t == "int64" || t == "uint64" || t == "ptr") return 8
    if (t == "uint8") return 1
    if (t == "uint16") return 2
    if (t == "uint32" || t == "int32") return 4
    if (t ~ /^Arr\[/) { s = t; sub(/^Arr\[/, "", s); sub(/\]$/, "", s); n = s; sub(/^.*:/, "", n); e = s; sub(/:[0-9]+$/, "", e); return n * ssz(e) }
    return SSIZE[t]
}
function sal(t,   s, e) {
    if (t == "int64" || t == "uint64" || t == "ptr") return 8
    if (t == "uint8") return 1
    if (t == "uint16") return 2
    if (t == "uint32" || t == "int32") return 4
    if (t ~ /^Arr\[/) { s = t; sub(/^Arr\[/, "", s); sub(/\]$/, "", s); e = s; sub(/:[0-9]+$/, "", e); return sal(e) }
    return SALIGN[t]
}
function rup(v, a) { return int((v + a - 1) / a) * a }
function elem_of(t,   s) { s = t; sub(/^Arr\[/, "", s); sub(/\]$/, "", s); sub(/:[0-9]+$/, "", s); return s }
function parse_structs(spec,   n, i, p, name, body, nf, j, f, off, al, a, sz) {
    n = split(spec, P, ";")
    for (i = 1; i <= n; i++) {
        p = P[i]; name = p; sub(/\{.*/, "", name); body = p; sub(/^[^{]*\{/, "", body); sub(/\}$/, "", body)
        nf = split(body, F, ","); off = 0; al = 1
        SNAMES[i] = name; SNF[name] = nf
        for (j = 1; j <= nf; j++) {
            f = F[j]; FN[name, j] = substr(f, 1, index(f, ":") - 1); FT[name, j] = substr(f, index(f, ":") + 1)
            a = sal(FT[name, j]); sz = ssz(FT[name, j])
            off = rup(off, a); FO[name, j] = off; off = off + sz; if (a > al) al = a
        }
        SSIZE[name] = rup(off, al); SALIGN[name] = al
    }
    NSTRUCT = n
}
function fieldindex(sname, fname,   j) { for (j = 1; j <= SNF[sname]; j++) if (FN[sname, j] == fname) return j; return 0 }
# resolve(path) sets RTYPE (the type of the designated object), ROFF (the byte offset in the twin buffer)
function resolve(path,   parts, n, k, tok, nm, idx, base, t, j, root) {
    root = path; deref = 0
    if (substr(root, 1, 1) == "*") { root = substr(root, 2); deref = 1 }
    n = split(root, parts, ".")
    tok = parts[1]; idx = ""
    if (tok ~ /\[/) { idx = tok; sub(/^[^\[]*\[/, "", idx); sub(/\]$/, "", idx); sub(/\[.*/, "", tok) }
    if (!(tok in VBASE)) { print "unknown variable " tok " in " path > "/dev/stderr"; exit 1 }
    ROFF = VBASE[tok]; RTYPE = VTYPE[tok]
    if (idx != "") { RTYPE = elem_of(RTYPE); ROFF = ROFF + idx * ssz(RTYPE) }
    for (k = 2; k <= n; k++) {
        tok = parts[k]; idx = ""
        if (tok ~ /\[/) { idx = tok; sub(/^[^\[]*\[/, "", idx); sub(/\]$/, "", idx); sub(/\[.*/, "", tok) }
        j = fieldindex(RTYPE, tok)
        if (j == 0) { print "unknown field " tok " of " RTYPE " in " path > "/dev/stderr"; exit 1 }
        ROFF = ROFF + FO[RTYPE, j]; RTYPE = FT[RTYPE, j]
        if (idx != "") { RTYPE = elem_of(RTYPE); ROFF = ROFF + idx * ssz(RTYPE) }
    }
}
function is_path(tok) { return tok ~ /^\*?[a-z][a-z0-9]*(\[[0-9]+\])?(\.[a-z][a-z0-9]*(\[[0-9]+\])?)*$/ }
function load_text(type, off) {
    if (type == "int64" || type == "uint64") return "load_i64(t_mem + " off ")"
    if (type == "uint8") return "load_u8(t_mem + " off ")"
    if (type == "uint16") return "t_ld16(t_mem + " off ")"
    return "t_ld32(t_mem + " off ")"
}
# expression translation: mode 1 the value program, mode 2 the twin
function xlate(expr, mode,   n, t, i, out, tok, rest) {
    n = split(expr, T, " "); out = ""
    for (i = 1; i <= n; i++) {
        tok = T[i]
        if (tok ~ /^sizeof:/) { rest = substr(tok, 8); out = out (mode == 1 ? "$sizeof(" rest ")" : SSIZE[rest]) }
        else if (is_path(tok)) {
            resolve(tok)
            if (mode == 1) out = out ((RTYPE == "int64") ? tok : "(" tok " as int64)")
            else out = out load_text(RTYPE, ROFF)
        } else out = out tok
        out = out (i < n ? " " : "")
    }
    return out
}
function store_text(type, off, val) {
    if (type == "int64" || type == "uint64") return "store_i64(t_mem + " off ", " val ");"
    if (type == "uint8") return "store_u8(t_mem + " off ", " val ");"
    if (type == "uint16") return "t_st16(t_mem + " off ", " val ");"
    return "t_st32(t_mem + " off ", " val ");"
}
function isnum(s) { return s ~ /^-?[0-9]+$/ }
function lvl1_store(path, expr,   x) {
    resolve(path)
    if (RTYPE == "int64") return path " <- " xlate(expr, 1) ";"
    if (isnum(expr)) return path " <- " expr ";"
    return path " <- (" xlate(expr, 1) ") as " RTYPE ";"
}
function twin_store(path, expr,   x, off, type) {
    resolve(path); off = ROFF; type = RTYPE
    return store_text(type, off, xlate(expr, 2))
}
function declare(sname, vname, count,   sz) {
    sz = ssz(sname) * (count == "" ? 1 : count)
    VBASE[vname] = NEXT; VTYPE[vname] = (count == "") ? sname : "Arr[" sname ":" count "]"
    NEXT = rup(NEXT + sz, 16)
}
function emit_case(name, structs, stmts, retexpr,   src, twin, n, i, st, w, dtype, a, lhs, rhs, sname, vname, cnt, k, f, tail) {
    delete VBASE; delete VTYPE; delete SSIZE; delete SALIGN; delete SNF; delete FN; delete FT; delete FO
    NEXT = 0
    parse_structs(structs)
    src = ""; twin = ""
    for (i = 1; i <= NSTRUCT; i++) {
        sname = SNAMES[i]; src = src "$struct:" sname " { "
        for (k = 1; k <= SNF[sname]; k++) src = src FT[sname, k] " " FN[sname, k] "; "
        src = src "}\n"
    }
    body1 = ""; body2 = ""
    n = split(stmts, ST, ";")
    for (i = 1; i <= n; i++) {
        st = ST[i]; gsub(/^ +| +$/, "", st); if (st == "") continue
        w = split(st, A, " ")
        if (A[1] == "d") { declare(A[2], A[3], ""); body1 = body1 "    $var: " A[2] " " A[3] ";\n" }
        else if (A[1] == "da") { declare(A[2], A[4], A[3]); body1 = body1 "    $var: Arr[" A[2] ":" A[3] "] " A[4] ";\n" }
        else if (A[1] == "i") {
            lhs = A[3]; sub(/=.*/, "", lhs); rhs = A[3]; sub(/^[^=]*=/, "", rhs)
            declare(A[2], lhs, ""); resolve(rhs)
            body1 = body1 "    $var: " A[2] " " lhs " <- " rhs ";\n"
            body2 = body2 "    t_cp(t_mem + " VBASE[lhs] ", t_mem + " ROFF ", " ssz(A[2]) ");\n"
        } else if (A[1] == "r") {
            lhs = A[2]; sub(/=.*/, "", lhs); rhs = A[2]; sub(/^[^=]*=/, "", rhs)
            resolve(rhs); VBASE[lhs] = ROFF; VTYPE[lhs] = RTYPE
            body1 = body1 "    $var: &" RTYPE " " lhs " <- &" rhs ";\n"
        } else {
            # an assignment: the text up to the first = is the target
            lhs = st; sub(/=.*/, "", lhs); rhs = st; sub(/^[^=]*=/, "", rhs); gsub(/ /, "", lhs); gsub(/^ +| +$/, "", rhs)
            resolve(lhs)
            if (RTYPE ~ /^[A-Za-z]/ && RTYPE !~ /^(int64|uint64|uint8|uint16|uint32|int32)$/ && RTYPE !~ /^Arr\[/) {
                dst = ROFF; sname = RTYPE; resolve(rhs)
                body1 = body1 "    " lhs " <- " rhs ";\n"
                body2 = body2 "    t_cp(t_mem + " dst ", t_mem + " ROFF ", " ssz(sname) ");\n"
            } else {
                body1 = body1 "    " lvl1_store(lhs, rhs) "\n"
                body2 = body2 "    " twin_store(lhs, rhs) "\n"
            }
        }
    }
    retexpr = substr(retexpr, 5)
    src = src "$fn:\"main\"() -> int64 {\n" body1 "    $ret (" xlate(retexpr, 1) ") % 251;\n}\n"
    twin = "$buf[uint8:" rup(NEXT, 16) + 16 "] t_mem;\n" HELPERS
    twin = twin "$fn:\"main\"() -> int64 {\n" body2 "    $ret (" xlate(retexpr, 2) ") % 251;\n}\n"
    f = OUT "/" name ".vtra"; printf "%s", src > f; close(f)
    f = OUT "/" name ".twin.vtra"; printf "%s", twin > f; close(f)
    COUNT++
}
BEGIN {
    HELPERS = "$fn:\"t_cp\"(int64 d, int64 s, int64 n) {\n    $var: int64 i <- 0;\n    $while (i < n) {\n        store_u8(d + i, load_u8(s + i));\n        i <- i + 1;\n    }\n    $ret;\n}\n"
    HELPERS = HELPERS "$fn:\"t_ld16\"(int64 a) -> int64 {\n    $ret load_u8(a) | (load_u8(a + 1) <&s 8);\n}\n"
    HELPERS = HELPERS "$fn:\"t_ld32\"(int64 a) -> int64 {\n    $ret load_u8(a) | (load_u8(a + 1) <&s 8) | (load_u8(a + 2) <&s 16) | (load_u8(a + 3) <&s 24);\n}\n"
    HELPERS = HELPERS "$fn:\"t_st16\"(int64 a, int64 v) {\n    store_u8(a, v & 255);\n    store_u8(a + 1, (v >&s 8) & 255);\n    $ret;\n}\n"
    HELPERS = HELPERS "$fn:\"t_st32\"(int64 a, int64 v) {\n    store_u8(a, v & 255);\n    store_u8(a + 1, (v >&s 8) & 255);\n    store_u8(a + 2, (v >&s 16) & 255);\n    store_u8(a + 3, (v >&s 24) & 255);\n    $ret;\n}\n"
    while ((getline line < SPECS) > 0) {
        if (line ~ /^#/ || line ~ /^ *$/) continue
        nf = split(line, C, "|")
        for (q = 1; q <= nf; q++) gsub(/^ +| +$/, "", C[q])
        emit_case(C[1], C[2], C[3], C[4])
    }
    print COUNT " struct_values cases" > "/dev/stderr"
}
