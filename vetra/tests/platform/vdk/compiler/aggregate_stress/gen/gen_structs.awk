# gen_structs.awk : randomized value-struct programs with awk-computed expectations (run with prng.awk).
# Variables: OUT (case directory), COUNT, SEED0, PRELUDE (file), CORRUPT (non-empty: corrupt every expectation, self-test).
# One program per seed: random nested structs (scalars of every width, arrays, nested structs, arrays of structs), a model of every
# storage cell kept in awk (a list of leaf values), and a random script of operations on lvalues (variables, array elements, fields of
# a wrapper struct, aliases through a pointer): construction by field stores and by literals (random field order, trailing commas),
# copy, self copy, copy through an alias, by-value pass (callee mutates its copy), by-value return, store through a pointer, swap.
# The expected output is the dump of the model; layout facts ($sizeof, $alignof) come from the natural layout rules computed here.
function setup_types() {
    NT[1] = "int8"; NT[2] = "uint8"; NT[3] = "int16"; NT[4] = "uint16"; NT[5] = "int32"; NT[6] = "uint32"; NT[7] = "int64"; NT[8] = "uint64"
    TS[1] = 1; TS[2] = 1; TS[3] = 2; TS[4] = 2; TS[5] = 4; TS[6] = 4; TS[7] = 8; TS[8] = 8
    split("0-128|-128 127|127 0|0 0-1|-1 1|1 100|100 0-77|-77", P[1], " ")
    split("0|0 255|255 1|1 128|128 200|200 77|77", P[2], " ")
    split("0-32768|-32768 32767|32767 0-1|-1 255|255 256|256 12345|12345", P[3], " ")
    split("0|0 65535|65535 1|1 32768|32768 255|255 256|256 40000|40000", P[4], " ")
    split("0-2147483647-1|-2147483648 2147483647|2147483647 0-1|-1 65536|65536 1000000007|1000000007 0-5|-5", P[5], " ")
    split("0|0 4294967295|4294967295 2147483648|2147483648 1|1 65535|65535 3000000000|3000000000", P[6], " ")
    split("0-9223372036854775807-1|-9223372036854775808 9223372036854775807|9223372036854775807 0-1|-1 4294967296|4294967296 123456789012345|123456789012345 0-987654321098|-987654321098", P[7], " ")
    split("0|0 18446744073709551615|-1 9223372036854775808|-9223372036854775808 4294967296|4294967296 1|1 12345678901234567890|-6101065172474983726", P[8], " ")
    NP[1] = 6; NP[2] = 6; NP[3] = 6; NP[4] = 7; NP[5] = 6; NP[6] = 5; NP[7] = 6; NP[8] = 6
}
function val_src(ty, k,   a) { if (k < 0) return "0"; split(P[ty][k + 1], a, "|"); return a[1] }
function val_prt(ty, k,   a) { if (k < 0) return "0"; split(P[ty][k + 1], a, "|"); return a[2] }
function rup(x, a) { return int((x + a - 1) / a) * a }
# type t layout: fields FK (1 scalar, 2 scalar array, 3 struct, 4 struct array), FA = scalar type or struct index, FL length
function build_type(t, scalar_only,   nf, j, k, off, al, sz, fa, fsz, fal) {
    nf = 1 + rnd(6); off = 0; al = 1
    for (j = 0; j < nf; j++) {
        k = rnd(100)
        if (scalar_only || t == 0 || k < 60) { FK[t, j] = 1; FA[t, j] = 1 + rnd(8); FL[t, j] = 1 }
        else if (k < 78) { FK[t, j] = 2; FA[t, j] = 1 + rnd(8); FL[t, j] = 1 + rnd(5) }
        else if (k < 94) { FK[t, j] = 3; FA[t, j] = rnd(t); FL[t, j] = 1 }
        else { FK[t, j] = 4; FA[t, j] = rnd(t); FL[t, j] = 1 + rnd(3) }
        if (FK[t, j] <= 2) { fsz = TS[FA[t, j]]; fal = fsz } else { fsz = SZ[FA[t, j]]; fal = AL[FA[t, j]] }
        fsz = fsz * FL[t, j]
        off = rup(off, fal); FO[t, j] = off; off += fsz
        if (fal > al) al = fal
    }
    NFD[t] = nf; AL[t] = al; SZ[t] = rup(off, al)
}
# leaves of type t appended to the list (path suffix, scalar type) under prefix
function flat(t, pre, c,   j, k, e) {
    for (j = 0; j < NFD[t]; j++) {
        if (FK[t, j] == 1) { LP[c] = pre ".f" j; LY[c] = FA[t, j]; c++ }
        else if (FK[t, j] == 2) { for (k = 0; k < FL[t, j]; k++) { LP[c] = pre ".f" j "[" k "]"; LY[c] = FA[t, j]; c++ } }
        else if (FK[t, j] == 3) c = flat(FA[t, j], pre ".f" j, c)
        else { for (k = 0; k < FL[t, j]; k++) c = flat(FA[t, j], pre ".f" j "[" k "]", c) }
    }
    return c
}
# literal text of type t from the value indices V[c..], returns text, advances LC; the fields are written in a random order
function lit(t, V,   j, k, s, order, n, tmp, i, piece, parts, txt) {
    for (j = 0; j < NFD[t]; j++) {
        if (FK[t, j] == 1) { piece[j] = val_src(FA[t, j], V[LC]); LC++ }
        else if (FK[t, j] == 2) { s = "["; for (k = 0; k < FL[t, j]; k++) { s = s (k ? ", " : "") val_src(FA[t, j], V[LC]); LC++ } piece[j] = s (chance(30) ? "," : "") "]" }
        else if (FK[t, j] == 3) piece[j] = lit(FA[t, j], V)
        else { s = "["; for (k = 0; k < FL[t, j]; k++) s = s (k ? ", " : "") lit(FA[t, j], V); piece[j] = s (chance(30) ? "," : "") "]" }
        order[j] = j
    }
    for (j = NFD[t] - 1; j > 0; j--) { k = rnd(j + 1); tmp = order[j]; order[j] = order[k]; order[k] = tmp }
    txt = SN[t] " { "
    for (j = 0; j < NFD[t]; j++) txt = txt (j ? ", " : "") "f" order[j] ": " piece[order[j]]
    return txt (chance(30) ? "," : "") " }"
}
function randvals(V, n,   i) { for (i = 0; i < n; i++) V[i] = rnd(NP[LY[i]]) }
function ostore(f, s) { if (CORRUPT != "" && !CDONE) { s = s "x"; CDONE = 1 } printf "%s", s > f }
function program(seed,   t, top, nl, i, j, k, src, name, ex, v, ns, op, a, b, nops, base, V, W2, text, c, nm, al, nmut, mi, mv, pi, setp_i, setp_v, cnt, ni, tmpS, wrap, nstore, who, W3)
{
    srnd(seed)
    setup_types()
    NS_ = 1 + rnd(4)
    for (t = 0; t < NS_; t++) {
        SN[t] = "T" t
        build_type(t, 0)
        nl = flat(t, "", 0); if (nl > 48) { build_type(t, 1) }
    }
    top = NS_ - 1
    nl = flat(top, "", 0)
    # wrapper struct: two tops and a tag
    wsz = 0
    src = ""
    for (t = 0; t < NS_; t++) {
        src = src "$struct:T" t " { "
        for (j = 0; j < NFD[t]; j++) {
            if (FK[t, j] == 1) src = src NT[FA[t, j]] " f" j "; "
            else if (FK[t, j] == 2) src = src "Arr[" NT[FA[t, j]] ":" FL[t, j] "] f" j "; "
            else if (FK[t, j] == 3) src = src "T" FA[t, j] " f" j "; "
            else src = src "Arr[T" FA[t, j] ":" FL[t, j] "] f" j "; "
        }
        src = src "}\n"
    }
    src = src "$struct:W { uint8 tag; T" top " x; int16 mid; T" top " y; }\n"
    # base value set and mutation sets
    randvals(BV, nl)
    # mk(): field stores in a random order
    for (i = 0; i < nl; i++) ORD[i] = i
    for (i = nl - 1; i > 0; i--) { k = rnd(i + 1); tmpS = ORD[i]; ORD[i] = ORD[k]; ORD[k] = tmpS }
    src = src "$fn:\"mk\"() -> T" top " {\n    $var: T" top " s;\n"
    for (i = 0; i < nl; i++) src = src "    s" LP[ORD[i]] " <- " val_src(LY[ORD[i]], BV[ORD[i]]) ";\n"
    src = src "    $ret s;\n}\n"
    LC = 0
    src = src "$fn:\"mk2\"() -> T" top " {\n    $ret " lit(top, BV) ";\n}\n"
    src = src "$fn:\"ident\"(T" top " s) -> T" top " { $ret s; }\n"
    src = src "$fn:\"pick\"(T" top " a, int64 c, T" top " b) -> T" top " {\n    $if (c == 0) { $ret a; }\n    $ret b;\n}\n"
    # mutate, touch, setp : fixed leaf assignments
    nmut = 1 + rnd(4)
    src = src "$fn:\"mutate\"(T" top " s) -> T" top " {\n"
    for (mi = 0; mi < nmut; mi++) { MI[mi] = rnd(nl); MV[mi] = rnd(NP[LY[MI[mi]]]); src = src "    s" LP[MI[mi]] " <- " val_src(LY[MI[mi]], MV[mi]) ";\n" }
    src = src "    $ret s;\n}\n"
    src = src "$fn:\"touch\"(T" top " s) -> int64 {\n"
    for (i = 0; i < nl && i < 6; i++) src = src "    s" LP[i] " <- " val_src(LY[i], rnd(NP[LY[i]])) ";\n"
    src = src "    $ret 0;\n}\n"
    npt = 1 + rnd(3)
    src = src "$fn:\"setp\"(&T" top " p) -> int64 {\n"
    for (mi = 0; mi < npt; mi++) { PI[mi] = rnd(nl); PV[mi] = rnd(NP[LY[PI[mi]]]); src = src "    p" LP[PI[mi]] " <- " val_src(LY[PI[mi]], PV[mi]) ";\n" }
    src = src "    $ret 0;\n}\n"
    # dump
    src = src "$fn:\"dump\"(T" top " s) -> int64 {\n"
    for (i = 0; i < nl; i++) src = src "    put_i64(s" LP[i] " as int64);" (i < nl - 1 ? " put_sp();" : " put_nl();") "\n"
    src = src "    $ret 0;\n}\n"
    src = src "$fn:\"dumpp\"(&T" top " p) -> int64 {\n"
    for (i = 0; i < nl; i++) src = src "    put_i64(p" LP[i] " as int64);" (i < nl - 1 ? " put_sp();" : " put_nl();") "\n"
    src = src "    $ret 0;\n}\n"
    # storages: 0..2 vars, 3..5 array elems, 6 w.x, 7 w.y
    NST = 8
    split("v0 v1 v2 arr[0] arr[1] arr[2] w.x w.y", NM_, " ")
    for (v = 0; v < NST; v++) for (i = 0; i < nl; i++) ST[v, i] = -1
    # aliases: pa -> v0, pb -> arr[1], pc -> w.y
    ALN[0] = "(*pa)"; ALN[4] = "(*pb)"; ALN[7] = "(*pc)"
    ALP[0] = "pa"; ALP[4] = "pb"; ALP[7] = "pc"
    body = "    $var: T" top " v0;\n    $var: T" top " v1;\n    $var: T" top " v2;\n    $var: Arr[T" top ":3] arr;\n    $var: W w;\n"
    body = body "    $var: &T" top " pa <- &v0;\n    $var: &T" top " pb <- &arr[1];\n    $var: &T" top " pc <- &w.y;\n"
    ex = ""
    nops = 12 + rnd(30)
    for (op = 0; op < nops; op++) {
        a = rnd(NST); b = rnd(NST)
        an = (a in ALN && chance(40)) ? ALN[a] : NM_[a + 1]
        bn = (b in ALN && chance(40)) ? ALN[b] : NM_[b + 1]
        k = rnd(13)
        if (k == 0) { body = body "    " an " <- mk();\n"; for (i = 0; i < nl; i++) ST[a, i] = BV[i] }
        else if (k == 1) { body = body "    " an " <- mk2();\n"; for (i = 0; i < nl; i++) ST[a, i] = BV[i] }
        else if (k == 2) { body = body "    " an " <- " bn ";\n"; for (i = 0; i < nl; i++) ST[a, i] = ST[b, i] }
        else if (k == 3) { body = body "    " an " <- ident(" bn ");\n"; for (i = 0; i < nl; i++) ST[a, i] = ST[b, i] }
        else if (k == 4) { body = body "    " an " <- mutate(" bn ");\n"; for (i = 0; i < nl; i++) TMPV[i] = ST[b, i]; for (mi = 0; mi < nmut; mi++) TMPV[MI[mi]] = MV[mi]; for (i = 0; i < nl; i++) ST[a, i] = TMPV[i] }
        else if (k == 5) { body = body "    touch(" bn ");\n" }
        else if (k == 6) { i = rnd(nl); mv = rnd(NP[LY[i]]); body = body "    " an LP[i] " <- " val_src(LY[i], mv) ";\n"; ST[a, i] = mv }
        else if (k == 7) { body = body "    setp(&" nm_of(b) ");\n"; for (mi = 0; mi < npt; mi++) ST[b, PI[mi]] = PV[mi] }
        else if (k == 8 || k == 9) { body = body "    dump(" bn ");\n"; ex = ex line_of(b, nl) }
        else if (k == 10) { body = body "    dumpp(&" nm_of(b) ");\n"; ex = ex line_of(b, nl) }
        else if (k == 11) { for (i = 0; i < nl; i++) V2[i] = rnd(NP[LY[i]]); LC = 0; body = body "    " an " <- " lit(top, V2) ";\n"; for (i = 0; i < nl; i++) ST[a, i] = V2[i] }
        else { c = rnd(2); body = body "    " an " <- pick(" bn ", " c ", " an ");\n"; if (c == 0) for (i = 0; i < nl; i++) ST[a, i] = ST[b, i]; }
    }
    # pick(b, c, a) returns b when c == 0 else a (the old a): model above handled both (c==1 leaves a unchanged)
    # swap v0 and v1 through a temporary then dump everything
    body = body "    $var: T" top " t <- v0;\n    v0 <- v1;\n    v1 <- t;\n"
    for (i = 0; i < nl; i++) { tmpS = ST[0, i]; ST[0, i] = ST[1, i]; ST[1, i] = tmpS }
    for (v = 0; v < NST; v++) { body = body "    dump(" NM_[v + 1] ");\n"; ex = ex line_of(v, nl) }
    # statics: initialised aggregates read, copied into and out of
    for (i = 0; i < nl; i++) { ST[8, i] = rnd(NP[LY[i]]); ST[9, i] = rnd(NP[LY[i]]); ST[10, i] = rnd(NP[LY[i]]) }
    for (i = 0; i < nl; i++) ST[11, i] = -1
    for (i = 0; i < nl; i++) { SV8[i] = ST[8, i]; SV9[i] = ST[9, i]; SV10[i] = ST[10, i] }
    LC = 0; l8 = lit(top, SV8); LC = 0; l9 = lit(top, SV9); LC = 0; l10 = lit(top, SV10)
    staticsrc = "$static: T" top " gs <- " l8 ";\n$static: Arr[T" top ":2] ga <- [" l9 ", " l10 "];\n$static: T" top " gz;\n"
    body = body "    dump(gs); dump(ga[0]); dump(ga[1]); dump(gz);\n"; ex = ex line_of(8, nl) line_of(9, nl) line_of(10, nl) line_of(11, nl)
    body = body "    gz <- gs; gs <- v0; ga[1] <- ga[0]; ga[0] <- gz;\n    dump(gs); dump(ga[0]); dump(ga[1]); dump(gz);\n"

    for (i = 0; i < nl; i++) { t8 = ST[8, i]; ST[11, i] = t8; ST[8, i] = ST[0, i]; ST[10, i] = ST[9, i]; ST[9, i] = t8 }
    ex = ex line_of(8, nl) line_of(9, nl) line_of(10, nl) line_of(11, nl)
    src = src staticsrc
    # layout facts
    for (t = 0; t < NS_; t++) { body = body "    put_i64($sizeof(T" t ")); put_sp(); put_i64($alignof(T" t ")); put_nl();\n"; ex = ex SZ[t] " " AL[t] "\n" }
    body = body "    $ret 0;\n"
    src = src "$fn:\"main\"() -> int64 {\n" body "}\n"
    return src SUBSEP ex
}
function nm_of(v) { return NM_[v + 1] }
function line_of(v, nl,   i, s) { s = ""; for (i = 0; i < nl; i++) s = s (i ? " " : "") val_prt(LY[i], ST[v, i]); return s "\n" }
BEGIN {
    getline_all(PRELUDE)
    for (n = 0; n < COUNT; n++) {
        seed = SEED0 + n
        r = program(seed)
        split(r, parts, SUBSEP)
        name = OUT "/structs_" seed
        printf "%s%s", PRE, parts[1] > (name ".vtra"); close(name ".vtra")
        ostore(name ".out", parts[2]); close(name ".out")
    }
}
function getline_all(f,   l) { PRE = ""; while ((getline l < f) > 0) PRE = PRE l "\n"; close(f) }
