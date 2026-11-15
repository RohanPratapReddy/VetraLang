# sum_static_data.awk : writes the cases of the category sum_static_data (language level 2, feature payloadenums, $static initialisers) from a table of
# specifications. Each case declares a payload enum E and several statics whose initialisers are variant constructors of constants; the program folds every
# byte of every static into a checksum, through &uint8 arithmetic:  fold(p, n) = sum over i < n of byte_i * (i + 1),  the main function returns
# (sum over the statics of fold * (k + 3)) % 251.  The expected status (NAME.rc) is computed here: the bytes of every static are modelled from the layout
# rule (tag uint32 at offset 0, padding zero, payload at 8 + the natural offset of the field, fields little endian, every other byte zero), written
# independently of the compiler.  Variables: OUT (directory), SPECS (file with lines  name | kind | variant ; variant ; ... ).
# Kinds: each (one static per variant, initialised), zero (one static without initialiser, then each variant initialised), array (one static array of
# all variants), wrap (a struct { uint8 pre; E e; uint8 post; } holding the first variant that has a payload, next to the plain statics).
# Variants and field types as in payload_layout.awk (int8 int16 int32 int64 uint8 uint16 uint32 uint64 bool au8 ai32 f8 rec duo inner deep).
function rup(v, a) { return int((v + a - 1) / a) * a }
# bytes_of(t, v): sets TS, TA, TT, TX (the constant expression) and fills BY[0 .. TS - 1] with the bytes of a value of the type from the seed v
function setbytes(off, width, base,   j) { for (j = 0; j < width; j++) BY[off + j] = (base + 17 * j) % 127 + 1 }
function bytes_of(t, v,   j, k) {
    delete BY
    for (j = 0; j < 64; j++) BY[j] = 0
    if (t == "int8" || t == "uint8") { TS = 1; TA = 1; TT = t; setbytes(0, 1, v); TX = BY[0]; return }
    if (t == "int16" || t == "uint16") { TS = 2; TA = 2; TT = t; setbytes(0, 2, v); TX = BY[0] + 256 * BY[1]; return }
    if (t == "int32" || t == "uint32") { TS = 4; TA = 4; TT = t; setbytes(0, 4, v); TX = BY[0] + 256 * BY[1] + 65536 * BY[2] + 16777216 * BY[3]; return }
    if (t == "int64" || t == "uint64") { TS = 8; TA = 8; TT = t; setbytes(0, 6, v); BY[6] = 0; BY[7] = 0
        TX = BY[0] + 256 * BY[1] + 65536 * BY[2] + 16777216 * BY[3] + 4294967296 * BY[4] + 1099511627776 * BY[5]; return }
    if (t == "bool") { TS = 1; TA = 1; TT = t; BY[0] = 1; TX = "true"; return }
    if (t == "au8") { TS = 3; TA = 1; TT = "Arr[uint8:3]"; setbytes(0, 3, v); TX = "[" BY[0] ", " BY[1] ", " BY[2] "]"; return }
    if (t == "ai32") { TS = 8; TA = 4; TT = "Arr[int32:2]"; setbytes(0, 8, v)
        TX = "[" (BY[0] + 256 * BY[1] + 65536 * BY[2] + 16777216 * BY[3]) ", " (BY[4] + 256 * BY[5] + 65536 * BY[6] + 16777216 * BY[7]) "]"; return }
    if (t == "f8") { TS = 1; TA = 1; TT = "F8"; BY[0] = 2; TX = "F8::C"; return }
    if (t == "rec") { TS = 16; TA = 8; TT = "S1"; setbytes(0, 4, v); setbytes(8, 6, v + 3)
        TX = "S1 { x: " (BY[0] + 256 * BY[1] + 65536 * BY[2] + 16777216 * BY[3]) ", y: " (BY[8] + 256 * BY[9] + 65536 * BY[10] + 16777216 * BY[11] + 4294967296 * BY[12] + 1099511627776 * BY[13]) " }"; return }
    if (t == "duo") { TS = 2; TA = 1; TT = "S2"; setbytes(0, 2, v); TX = "S2 { a: " BY[0] ", b: " BY[1] " }"; return }
    if (t == "inner") { TS = 16; TA = 8; TT = "Inner"; BY[0] = 1; setbytes(8, 2, v); TX = "Inner::I1(" (BY[8] + 256 * BY[9]) ")"; return }
    if (t == "deep") { TS = 24; TA = 8; TT = "Deep"; BY[0] = 1; BY[8] = 1; setbytes(16, 2, v); TX = "Deep::D1(Inner::I1(" (BY[16] + 256 * BY[17]) "))"; return }
    print "sum_static_data.awk: unknown field type " t > "/dev/stderr"; exit 1
}
function helpers() {
    return "$struct:S1 { int32 x; int64 y; }\n$struct:S2 { uint8 a; uint8 b; }\n$enum: F8 : uint8 { A, B, C }\n$enum: Inner { I0, I1(int16) }\n$enum: Deep { D0, D1(Inner) }\n"
}
# parse(variants): fills NV, VN[i] (name), VS[i] (shape), VB[i] (field list text), DECL (the declaration), ESIZE
function parse(variants,   i, v, body, nf, F, k, off, maxp, ft) {
    NV = split(variants, VV, ";"); DECL = ""; maxp = 0
    for (i = 1; i <= NV; i++) {
        v = VV[i]; gsub(/^ +| +$/, "", v)
        VN[i] = v; sub(/[({].*/, "", VN[i])
        if (v ~ /\(/) { VS[i] = 1; body = v; sub(/^[^(]*\(/, "", body); sub(/\)$/, "", body) }
        else if (v ~ /\{/) { VS[i] = 2; body = v; sub(/^[^{]*\{/, "", body); sub(/\}$/, "", body) }
        else { VS[i] = 0; body = "" }
        VB[i] = body
        DECL = DECL (i > 1 ? ", " : "")
        if (VS[i] == 0) { DECL = DECL VN[i]; continue }
        nf = split(body, F, ","); off = 0
        DECL = DECL VN[i] (VS[i] == 1 ? "(" : " { ")
        for (k = 1; k <= nf; k++) {
            ft = F[k]; gsub(/ /, "", ft); bytes_of(ft, 1)
            off = rup(off, TA) + TS
            DECL = DECL (VS[i] == 1 ? (k > 1 ? ", " : "") TT : TT " f" (k - 1) "; ")
        }
        DECL = DECL (VS[i] == 1 ? ")" : "}")
        if (off > maxp) maxp = off
    }
    ESIZE = 8 + rup(maxp, 8)
}
# value(i, seed): builds the constructor expression of variant i and fills OB[0 .. ESIZE - 1] with its bytes
function value(i, seed,   nf, F, k, off, ft, ctor, j, v) {
    for (j = 0; j < ESIZE; j++) OB[j] = 0
    OB[0] = (i - 1) % 256
    if (VS[i] == 0) return "E::" VN[i]
    nf = split(VB[i], F, ","); off = 0; ctor = ""
    for (k = 1; k <= nf; k++) {
        ft = F[k]; gsub(/ /, "", ft)
        v = 1 + (seed * 13 + k * 7) % 100
        bytes_of(ft, v)
        off = rup(off, TA)
        for (j = 0; j < TS; j++) OB[8 + off + j] = BY[j]
        off = off + TS
        ctor = ctor (k > 1 ? ", " : "") (VS[i] == 1 ? "" : "f" (k - 1) ": ") TX
    }
    return "E::" VN[i] (VS[i] == 1 ? "(" ctor ")" : " { " ctor " }")
}
function fold(arr, n,   i, s) { s = 0; for (i = 0; i < n; i++) s = s + arr[i] * (i + 1); return s }
function emit_case(name, kind, variants,   i, k, src, decls, mainbody, total, w, nstat, FB, j, first, expr, wsz, woff, HB, t, ex) {
    parse(variants); decls = ""; mainbody = ""; total = 0; nstat = 0
    if (kind == "zero") {
        nstat++; w = nstat + 2
        decls = decls "$static: E z0;\n"
        mainbody = mainbody "    r += fold(&z0 as &uint8, $sizeof(E)) * " w ";\n"
    }
    if (kind == "each" || kind == "zero") {
        for (i = 1; i <= NV; i++) {
            expr = value(i, i)
            nstat++; w = nstat + 2
            decls = decls "$static: E s" nstat " <- " expr ";\n"
            mainbody = mainbody "    r += fold(&s" nstat " as &uint8, $sizeof(E)) * " w ";\n"
            total = total + fold(OB, ESIZE) * w
        }
    }
    if (kind == "array") {
        nstat++; w = nstat + 2; expr = ""
        for (j = 0; j < NV * ESIZE; j++) AB[j] = 0
        for (i = 1; i <= NV; i++) {
            expr = expr (i > 1 ? ", " : "") value(i, i + 3)
            for (j = 0; j < ESIZE; j++) AB[(i - 1) * ESIZE + j] = OB[j]
        }
        decls = decls "$static: Arr[E:" NV "] a" nstat " <- [" expr "];\n"
        mainbody = mainbody "    r += fold(&a" nstat " as &uint8, $sizeof(E) * " NV ") * " w ";\n"
        total = total + fold(AB, NV * ESIZE) * w
    }
    if (kind == "wrap") {
        first = 0
        for (i = 1; i <= NV; i++) if (VS[i] != 0) { first = i; break }
        expr = value(first, 5)
        wsz = rup(8 + ESIZE + 1, 8)
        for (j = 0; j < wsz; j++) HB[j] = 0
        HB[0] = 7; for (j = 0; j < ESIZE; j++) HB[8 + j] = OB[j]; HB[8 + ESIZE] = 9
        nstat++; w = nstat + 2
        decls = decls "$struct:H { uint8 pre; E e; uint8 post; }\n$static: H h" nstat " <- H { pre: 7, e: " expr ", post: 9 };\n"
        mainbody = mainbody "    r += fold(&h" nstat " as &uint8, $sizeof(H)) * " w ";\n"
        total = total + fold(HB, wsz) * w
        # a plain static of the first variant next to the wrapper
        nstat++; w = nstat + 2
        decls = decls "$static: E p" nstat " <- " expr ";\n"
        mainbody = mainbody "    r += fold(&p" nstat " as &uint8, $sizeof(E)) * " w ";\n"
        total = total + fold(OB, ESIZE) * w
    }
    src = helpers() "$enum: E { " DECL " }\n" decls \
          "$fn:\"fold\"(&uint8 p, int64 n) -> uint64 {\n    $var: uint64 r <- 0;\n    $var: int64 i <- 0;\n    $while (i < n) {\n        r += (*(p + i)) as uint64 * ((i + 1) as uint64);\n        i += 1;\n    }\n    $ret r;\n}\n" \
          "$fn:\"main\"() -> int64 {\n    $var: uint64 r <- 0;\n" mainbody "    $ret (r % 251) as int64;\n}\n"
    printf "%s", src > (OUT "/" name ".vtra"); close(OUT "/" name ".vtra")
    printf "%d\n", total % 251 > (OUT "/" name ".rc"); close(OUT "/" name ".rc")
}
BEGIN {
    while ((getline line < SPECS) > 0) {
        if (line ~ /^#/ || line ~ /^[ \t]*$/) continue
        split(line, PT, "|")
        nm = PT[1]; gsub(/ /, "", nm); kd = PT[2]; gsub(/ /, "", kd)
        emit_case(nm, kd, PT[3])
    }
}
