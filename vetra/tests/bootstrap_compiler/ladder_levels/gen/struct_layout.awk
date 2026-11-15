# struct_layout.awk : writes the cases of the category struct_layout (language level 1c, feature structvalues) from a table of specifications.
# Each case declares enums and structs and returns  ($sizeof(S) * 3 + $alignof(S) * 5 + sum of offset_k * (7 + 4k)) % 251  where S is the last struct
# and offset_k is the byte offset of field k, read at run time as the difference of two addresses (&s.f as uint64) - (&s as uint64). The expected exit
# status (NAME.rc) is computed here by an awk model of the natural layout of spec/level_one_c_semantics.md section 2.3, written independently of the compiler.
# Variables: OUT (directory), SPECS (file). A line:   name | E1:uint16 ; E2:uint8 | S1{a:int64,b:uint8} ; S2{x:S1,y:uint16}
# Field types: the scalars, ptr, &T, &[T], str, Arr[T:n], $fn(...)->R written without commas or spaces, struct and enum names.
function rup(v, a) { return int((v + a - 1) / a) * a }
function ssz(t,   e, n) {
    if (t == "int64" || t == "uint64" || t == "ptr" || t ~ /^&[^\[]/ || t ~ /^\$fn/) return 8
    if (t == "uint8" || t == "int8" || t == "bool") return 1
    if (t == "uint16" || t == "int16") return 2
    if (t == "uint32" || t == "int32") return 4
    if (t == "str" || t ~ /^&\[/) return 16
    if (t ~ /^Arr\[/) { e = elem(t); n = cnt(t); return n * ssz(e) }
    if (t in ENUMSZ) return ENUMSZ[t]
    return SZ[t]
}
function sal(t,   e) {
    if (t == "int64" || t == "uint64" || t == "ptr" || t ~ /^&/ || t ~ /^\$fn/ || t == "str") return 8
    if (t == "uint8" || t == "int8" || t == "bool") return 1
    if (t == "uint16" || t == "int16") return 2
    if (t == "uint32" || t == "int32") return 4
    if (t ~ /^Arr\[/) return sal(elem(t))
    if (t in ENUMSZ) return ENUMSZ[t]
    return AL[t]
}
function elem(t,   s) { s = t; sub(/^Arr\[/, "", s); sub(/\]$/, "", s); sub(/:[0-9]+$/, "", s); return s }
function cnt(t,   s) { s = t; sub(/\]$/, "", s); sub(/^.*:/, "", s); return s + 0 }
function spelled(t) { gsub(/->/, " -> ", t); return t }
function emit_case(name, enums, structs,   ne, i, p, en, un, src, ns, nf, f, off, al, k, last, total, sname, body, ft, fn, a, s, lastnf) {
    delete ENUMSZ; delete SZ; delete AL
    src = ""
    ne = split(enums, E, ";")
    for (i = 1; i <= ne; i++) {
        p = E[i]; gsub(/ /, "", p); if (p == "") continue
        en = p; sub(/:.*/, "", en); un = p; sub(/^[^:]*:/, "", un)
        ENUMSZ[en] = (un == "uint8" || un == "int8") ? 1 : (un == "uint16" || un == "int16") ? 2 : (un == "uint32" || un == "int32") ? 4 : 8
        src = src "$enum: " en " : " un " { A, B }\n"
    }
    ns = split(structs, S, ";")
    for (i = 1; i <= ns; i++) {
        p = S[i]; gsub(/^ +| +$/, "", p); sname = p; sub(/\{.*/, "", sname)
        body = p; sub(/^[^{]*\{/, "", body); sub(/\}$/, "", body)
        nf = split(body, F, ","); off = 0; al = 1
        src = src "$struct:" sname " { "
        for (k = 1; k <= nf; k++) {
            fn = substr(F[k], 1, index(F[k], ":") - 1); ft = substr(F[k], index(F[k], ":") + 1)
            a = sal(ft); off = rup(off, a); FOFF[sname, k] = off; FNAME[sname, k] = fn; off = off + ssz(ft); if (a > al) al = a
            src = src spelled(ft) " " fn "; "
        }
        src = src "}\n"
        SZ[sname] = rup(off, al); AL[sname] = al; NFLD[sname] = nf; last = sname
    }
    total = SZ[last] * 3 + AL[last] * 5
    src = src "$fn:\"main\"() -> int64 {\n    $var: " last " s;\n    $var: uint64 base <- &s as uint64;\n    $var: uint64 r <- $sizeof(" last ") * 3 + $alignof(" last ") * 5;\n"
    for (k = 1; k <= NFLD[last]; k++) {
        src = src "    r += ((&s." FNAME[last, k] " as uint64) - base) * " (7 + 4 * k) ";\n"
        total = total + FOFF[last, k] * (7 + 4 * k)
    }
    src = src "    $ret (r % 251) as int64;\n}\n"
    f = OUT "/" name ".vtra"; printf "%s", src > f; close(f)
    f = OUT "/" name ".rc"; if (total % 251 != 0) printf "%d\n", total % 251 > f; else system("rm -f " f); close(f)
    COUNT++
}
BEGIN {
    while ((getline line < SPECS) > 0) {
        if (line ~ /^#/ || line ~ /^ *$/) continue
        n = split(line, C, "|")
        for (q = 1; q <= n; q++) gsub(/^ +| +$/, "", C[q])
        emit_case(C[1], C[2], C[3])
    }
    print COUNT " struct_layout cases" > "/dev/stderr"
}
