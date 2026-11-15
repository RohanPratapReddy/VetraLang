# payload_layout.awk : writes the cases of the category payload_layout (language level 2, feature payloadenums) from a table of specifications and from
# the grids computed below. Every case declares the helper types, one payload enum E, builds one value of every variant with distinct field values and
# returns  ($sizeof(E) * 3 + $alignof(E) * 5 + the tag of every value read through &uint32 times a weight + the byte at the offset of every probe times a
# weight) % 251;  a probe is a byte of a field that the construction makes non-zero, read through &uint8 arithmetic at 8 + the field offset + the position of
# the byte in the field. The expected exit status (NAME.rc) is computed here by an awk model of the layout rule of spec/level_two_semantics.md section 2.2
# (tag uint32 at offset 0, payload at offset 8, fields at natural alignment relative to 8, size 8 + roundup(largest payload, 8), alignment 8), written
# independently of the compiler.
# Variables: OUT (directory), SPECS (file with lines  name | variant ; variant ; ... ), GRID (1 writes the generated grids too).
# A variant:  U  (unit) | A(int8,int64) (tuple) | B{int32,int32} (named, the fields are called f0, f1, ...).
# Field types: int8 int16 int32 int64 uint8 uint16 uint32 uint64 bool refint (&int64, always null) str au8 (Arr[uint8:3]) ai32 (Arr[int32:2]) ai64 (Arr[int64:1])
# f8 (a fieldless enum over uint8) f16 (over uint16) rec (struct { int32 x; int64 y; }) duo (struct { uint8 a; uint8 b; }) inner (payload enum, 16 bytes) deep (payload
# enum that holds an inner, 24 bytes).
function rup(v, a) { return int((v + a - 1) / a) * a }
# tinfo(t, v): sets TS, TA (size, alignment), TX (the expression that builds a value of the type from the seed v), TP (probes "pos:byte;..."), TT (spelling)
function tinfo(t, v) {
    TP = ""
    if (t == "int8" || t == "uint8") { TS = 1; TA = 1; TX = v; TP = "0:" v; TT = t; return }
    if (t == "int16" || t == "uint16") { TS = 2; TA = 2; TX = v; TP = "0:" v; TT = t; return }
    if (t == "int32" || t == "uint32") { TS = 4; TA = 4; TX = v; TP = "0:" v; TT = t; return }
    if (t == "int64" || t == "uint64") { TS = 8; TA = 8; TX = v; TP = "0:" v; TT = t; return }
    if (t == "bool") { TS = 1; TA = 1; TX = "true"; TP = "0:1"; TT = t; return }
    if (t == "refint") { TS = 8; TA = 8; TX = "0"; TP = "0:0"; TT = "&int64"; return }
    if (t == "str") { TS = 16; TA = 8; TX = "\"a\""; TP = "8:1"; TT = "str"; return }
    if (t == "au8") { TS = 3; TA = 1; TX = "[" v ", " v + 1 ", " v + 2 "]"; TP = "0:" v ";1:" v + 1 ";2:" v + 2; TT = "Arr[uint8:3]"; return }
    if (t == "ai32") { TS = 8; TA = 4; TX = "[" v ", " v + 1 "]"; TP = "0:" v ";4:" v + 1; TT = "Arr[int32:2]"; return }
    if (t == "ai64") { TS = 8; TA = 8; TX = "[" v "]"; TP = "0:" v; TT = "Arr[int64:1]"; return }
    if (t == "f8") { TS = 1; TA = 1; TX = "F8::C"; TP = "0:2"; TT = "F8"; return }
    if (t == "f16") { TS = 2; TA = 2; TX = "F16::D"; TP = "0:3"; TT = "F16"; return }
    if (t == "rec") { TS = 16; TA = 8; TX = "S1 { x: " v ", y: " v + 1 " }"; TP = "0:" v ";8:" v + 1; TT = "S1"; return }
    if (t == "duo") { TS = 2; TA = 1; TX = "S2 { a: " v ", b: " v + 1 " }"; TP = "0:" v ";1:" v + 1; TT = "S2"; return }
    if (t == "inner") { TS = 16; TA = 8; TX = "Inner::I1(" v ")"; TP = "0:1;8:" v; TT = "Inner"; return }
    if (t == "deep") { TS = 24; TA = 8; TX = "Deep::D1(Inner::I1(" v "))"; TP = "0:1;8:1;16:" v; TT = "Deep"; return }
    print "payload_layout.awk: unknown field type " t > "/dev/stderr"; exit 1
}
function helpers() {
    return "$struct:S1 { int32 x; int64 y; }\n$struct:S2 { uint8 a; uint8 b; }\n$enum: F8 : uint8 { A, B, C }\n$enum: F16 : uint16 { A, B, C, D }\n" \
           "$enum: Inner { I0, I1(int16) }\n$enum: Deep { D0, D1(Inner) }\n"
}
# emit_case(name, variants): writes NAME.vtra and NAME.rc
function emit_case(name, variants,   nv, i, v, vd, shape, body, nf, f, ft, k, off, decl, ctor, maxp, src, total, seed, probes, np, p, pos, val, w, q, main, pname, base, endoff, first) {
    nv = split(variants, V, ";")
    decl = ""; main = ""; maxp = 0; total = 0; q = 0; seed = 0
    for (i = 1; i <= nv; i++) {
        v = V[i]; gsub(/^ +| +$/, "", v)
        vd = v; sub(/[({].*/, "", vd)
        if (v ~ /\(/) { shape = 1; body = v; sub(/^[^(]*\(/, "", body); sub(/\)$/, "", body) }
        else if (v ~ /\{/) { shape = 2; body = v; sub(/^[^{]*\{/, "", body); sub(/\}$/, "", body) }
        else { shape = 0; body = "" }
        if (i > 1) decl = decl ", "
        pname = "v" i
        if (shape == 0) {
            decl = decl vd
            main = main "    $var: E " pname " <- E::" vd ";\n"
            endoff = 0
            probes = ""
        } else {
            nf = split(body, F, ",")
            off = 0; ctor = ""; probes = ""
            if (shape == 1) decl = decl vd "("; else decl = decl vd " { "
            for (k = 1; k <= nf; k++) {
                ft = F[k]; gsub(/ /, "", ft)
                seed = seed + 1; val = 1 + (seed * 7) % 100
                tinfo(ft, val)
                off = rup(off, TA)
                np = split(TP, P, ";")
                for (p = 1; p <= np; p++) { split(P[p], PV, ":"); probes = probes (probes == "" ? "" : ";") (off + PV[1]) ":" PV[2] }
                off = off + TS
                if (shape == 1) { decl = decl (k > 1 ? ", " : "") TT; ctor = ctor (k > 1 ? ", " : "") TX }
                else { decl = decl TT " f" (k - 1) "; "; ctor = ctor (k > 1 ? ", " : "") "f" (k - 1) ": " TX }
            }
            decl = decl (shape == 1 ? ")" : "}")
            endoff = off
            main = main "    $var: E " pname " <- E::" vd (shape == 1 ? "(" ctor ")" : " { " ctor " }") ";\n"
        }
        if (endoff > maxp) maxp = endoff
        # the reads of this value: the tag, then every probe
        q = q + 1; w = 7 + 4 * q
        main = main "    r += (*(&" pname " as &uint32)) as uint64 * " w ";\n"
        total = total + (i - 1) * w
        if (probes != "") {
            main = main "    $var: &uint8 p" i " <- &" pname " as &uint8;\n"
            np = split(probes, P, ";")
            for (p = 1; p <= np; p++) {
                split(P[p], PV, ":")
                q = q + 1; w = 7 + 4 * q
                main = main "    r += (*(p" i " + " (8 + PV[1]) ")) as uint64 * " w ";\n"
                total = total + PV[2] * w
            }
        }
    }
    esize = 8 + rup(maxp, 8)
    total = total + esize * 3 + 8 * 5
    src = helpers() "$enum: E { " decl " }\n$fn:\"main\"() -> int64 {\n    $var: uint64 r <- $sizeof(E) * 3 + $alignof(E) * 5;\n" main "    $ret (r % 251) as int64;\n}\n"
    printf "%s", src > (OUT "/" name ".vtra"); close(OUT "/" name ".vtra")
    printf "%d\n", total % 251 > (OUT "/" name ".rc"); close(OUT "/" name ".rc")
}
BEGIN {
    while ((getline line < SPECS) > 0) {
        if (line ~ /^#/ || line ~ /^[ \t]*$/) continue
        n = index(line, "|"); name = substr(line, 1, n - 1); gsub(/ /, "", name)
        emit_case(name, substr(line, n + 1))
    }
    if (GRID != 1) exit 0
    nt = split("int8 int16 int32 int64 uint8 uint16 uint32 uint64 bool refint str au8 ai32 ai64 f8 f16 rec duo inner", T, " ")
    # every ordered pair of field types in one variant, next to a unit variant and a one field variant
    for (i = 1; i <= nt; i++) for (j = 1; j <= nt; j++)
        emit_case("generated_pair_" T[i] "_then_" T[j], "Unit;Pair(" T[i] "," T[j] ");One(" T[j] ")")
    # every triple of the five scalar kinds that differ most in size and alignment
    ns = split("int8 int16 int32 int64 bool", S, " ")
    for (i = 1; i <= ns; i++) for (j = 1; j <= ns; j++) for (k = 1; k <= ns; k++)
        emit_case("generated_triple_" S[i] "_" S[j] "_" S[k], "Triple{" S[i] "," S[j] "," S[k] "}")
    # growing variant lists: 1, 2, 3, 16, 17, 100, 254 and 255 variants, each variant holds one field of a rotating type
    nc = split("1 2 3 16 17 100 254 255", C, " ")
    nr = split("int8 int16 int32 int64 bool str au8 rec", R, " ")
    for (c = 1; c <= nc; c++) {
        list = ""
        for (i = 1; i <= C[c]; i++) list = list (i > 1 ? ";" : "") (i % 3 == 0 ? "U" i : "V" i "(" R[(i % nr) + 1] ")")
        emit_case("generated_variants_" C[c], list)
    }
    # growing field lists in one variant: 1, 2, 7, 8, 9, 64 and 255 fields of a rotating type
    nc = split("1 2 7 8 9 64 255", C, " ")
    for (c = 1; c <= nc; c++) {
        list = "Wide("
        for (i = 1; i <= C[c]; i++) list = list (i > 1 ? "," : "") R[(i % nr) + 1]
        emit_case("generated_fields_" C[c], list ")")
    }
}
