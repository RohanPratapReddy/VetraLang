# type_model.awk : writes generated cases (NAME.src with NAME.want or NAME.err) for probes/type_probe.vtra from an awk model of the typing
# rules of spec/level_one_b_semantics.md sections 2 to 4, written from the specification and independent of the compiler.
# Variables: OUT (directory), SEED (fixed integer seed of the generator), COUNT (random type tables, ten per file).
# Families: random type tables (size, alignment, slots, access), the binary operator matrix, the conversion matrix and the cast matrix.
# Every erroring pair is a case of its own because a diagnostic ends the probe.
function rnd(n) { SEEDV = (SEEDV * 48271) % 2147483647; return int(SEEDV / 256) % n }
function sizeof_s(k) { return (k == "uint8" || k == "bool" || k == "int8") ? 1 : (k == "int16" || k == "uint16") ? 2 : (k == "int32" || k == "uint32") ? 4 : 8 }
function acc_s(k) { return (k == "uint8" || k == "bool") ? 1 : k == "int8" ? 2 : k == "uint16" ? 3 : k == "int16" ? 4 : k == "uint32" ? 5 : k == "int32" ? 6 : 7 }
# a type is built as an id with spelling TXT, printed form FRM, size SZ, alignment AL, slots SL, access AC
function mkscalar(k,   id) { id = ++N; TXT[id] = k; FRM[id] = k; SZ[id] = sizeof_s(k); AL[id] = SZ[id]; SL[id] = 1; AC[id] = acc_s(k); return id }
function mkref(e,   id) { id = ++N; TXT[id] = "&" TXT[e]; FRM[id] = "&" FRM[e]; SZ[id] = 8; AL[id] = 8; SL[id] = 1; AC[id] = 7; return id }
function mkslice(e,   id) { id = ++N; TXT[id] = "&[" TXT[e] "]"; FRM[id] = (FRM[e] == "uint8") ? "str" : "&[" FRM[e] "]"; SZ[id] = 16; AL[id] = 8; SL[id] = 2; AC[id] = 8; return id }
function mkarray(e, n,   id) {
    id = ++N; TXT[id] = "Arr[" TXT[e] ":" n "]"; FRM[id] = "Arr[" FRM[e] ":" n "]"; SZ[id] = SZ[e] * n; AL[id] = AL[e]
    SL[id] = int((SZ[id] + 7) / 8); if (SL[id] < 1) SL[id] = 1; AC[id] = 0; return id
}
function randtype(depth,   r, e) {
    if (depth <= 0) return mkscalar(SC[1 + rnd(10)])
    r = rnd(8)
    if (r <= 1) return mkscalar(SC[1 + rnd(10)])
    e = randtype(depth - 1)
    if (r == 2 || r == 3) return mkref(e)
    if (r == 4) return mkslice(e)
    return mkarray(e, 1 + rnd(9))
}
function emit(name, src, want,   f) { f = OUT "/" name ".src"; printf "%s\n", src > f; close(f); f = OUT "/" name ".want"; printf "%s", want > f; close(f) }
function emiterr(name, src, msg,   f) { f = OUT "/" name ".src"; printf "%s\n", src > f; close(f); f = OUT "/" name ".err"; printf "[ERR_BOOT_001] %s (%s.src:1)\n", msg, name > f; close(f) }
# operand specs of the matrix: text, class (r typed pointer, p ptr, i integer, b bool, f slice, a array, s string literal, c c string), form
function addspec(txt, cls, frm) { NS++; ST[NS] = txt; SCL[NS] = cls; SF[NS] = frm }
function binmodel(op, a, b,   ca, cb, fa, fb, sa, sb) {
    ca = SCL[a]; cb = SCL[b]
    if (ca != "r" && ca != "f" && ca != "a" && cb != "r" && cb != "f" && cb != "a") return "none"
    fa = (ca == "f" || ca == "a"); fb = (cb == "f" || cb == "a")
    if (fa || fb) {
        sa = (SF[a] == "str" || ca == "s"); sb = (SF[b] == "str" || cb == "s")
        if ((op == "==" || op == "!=") && sa && sb) return "bool"
        if ((op == "==" || op == "!=") && (ca == "f" || ca == "s") && (cb == "f" || cb == "s")) return "E:only strings and byte slices can be compared with == and !="
        return "E:a slice, string or array cannot be an operand of this operator"
    }
    if (op == "==" || op == "!=" || op == "<" || op == "<=" || op == ">" || op == ">=" || op == "&&" || op == "||") return "bool"
    if (op == "+" && ca == "r" && cb == "i") return SF[a]
    if (op == "+" && cb == "r" && ca == "i") return SF[b]
    if (op == "-" && ca == "r" && cb == "i") return SF[a]
    return "E:a typed pointer takes only + or - with an integer"
}
# the conversion of source s into destination d: dcls and dform describe the destination, SCL, SF, SV the source
function convmodel(dcls, dform, s,   sc) {
    sc = SCL[s]
    if (dcls != "r" && dcls != "f" && dcls != "a" && sc != "r" && sc != "f" && sc != "a") return "ok " SF[s]
    if (dform == SF[s] && SV[s] == -2) return "ok " SF[s]
    if ((dcls == "p" && sc == "r") || (dcls == "r" && sc == "p")) return "ok " SF[s]
    if (dcls == "r" && (sc == "s" || sc == "c")) return "ok ptr"
    if (dcls == "r" && SV[s] == 0) return "ok lit"
    if (dcls == "f" && dform == "str" && sc == "s") return "ok str"
    return "E:E1000 type mismatch"
}
function castmodel(dk, sk) {
    if (dk == "f" || dk == "a" || sk == "f" || sk == "a") return 0
    if (sk == "r") return (dk == "r" || dk == "p" || dk == "i") ? 1 : 0
    if (dk == "b") return 0
    return (sk == "i" || sk == "b" || sk == "p") ? 1 : 0
}
BEGIN {
    SEEDV = SEED * 7919 + 1
    split("int8 int16 int32 int64 uint8 uint16 uint32 uint64 bool ptr", SC, " ")
    # ---- random type tables, ten types per file
    for (file = 1; file <= COUNT / 10; file++) {
        src = ""; want = ""
        for (k = 1; k <= 10; k++) {
            N = 0; delete TXT; delete FRM
            t = randtype(1 + rnd(4))
            src = src (k > 1 ? "\n" : "") "type " TXT[t] ";"
            want = want FRM[t] " size=" SZ[t] " align=" AL[t] " slots=" SL[t] " access=" AC[t] "\n"
        }
        emit(sprintf("table_random_%03d", file), src, want)
    }
    # ---- binary operator matrix
    addspec("val &int32", "r", "&int32"); addspec("val &int64", "r", "&int64"); addspec("val &&uint8", "r", "&&uint8")
    addspec("val ptr", "p", "ptr"); addspec("val int64", "i", "int64"); addspec("val uint8", "i", "uint8"); addspec("val int32", "i", "int32")
    addspec("val bool", "b", "bool"); addspec("zero", "i", "lit"); addspec("five", "i", "lit")
    addspec("val str", "f", "str"); addspec("val &[int32]", "f", "&[int32]"); addspec("val Arr[int8:2]", "a", "Arr[int8:2]")
    addspec("strlit", "s", "ptr"); addspec("cstr", "c", "ptr")
    nops = split("+ - * // % & | ^ <&s >&s == != < <= > >= && ||", OPS, " ")
    for (o = 1; o <= nops; o++) for (a = 1; a <= NS; a++) for (b = 1; b <= NS; b++) {
        r = binmodel(OPS[o], a, b)
        name = sprintf("matrix_binary_%02d_%02d_%02d", o, a, b)
        src = "bin " OPS[o] " " ST[a] ", " ST[b] ";"
        if (r ~ /^E:/) emiterr(name, src, substr(r, 3)); else emit(name, src, r "\n")
    }
    # ---- conversion matrix: every destination against values of every destination type, zero, five and both string literals
    nd = split("int64 uint64 uint8 bool ptr &int32 &int64 &&uint8 str &[int32] Arr[int32:3] Arr[int32:4]", DT, " ")
    split("o o o o p r r r f f a a", dcl, " ")
    for (d = 1; d <= nd; d++) {
        NS = 0
        for (k = 1; k <= nd; k++) {
            addspec("val " DT[k], (dcl[k] == "o" ? (DT[k] == "bool" ? "b" : "i") : dcl[k]), DT[k]); SV[NS] = -2
        }
        addspec("zero", "i", "lit"); SV[NS] = 0
        addspec("five", "i", "lit"); SV[NS] = 5
        addspec("strlit", "s", "ptr"); SV[NS] = -1
        addspec("cstr", "c", "ptr"); SV[NS] = -1
        for (s = 1; s <= NS; s++) {
            r = convmodel(dcl[d], DT[d], s)
            name = sprintf("matrix_convert_%02d_%02d", d, s)
            src = "conv " DT[d] ", " ST[s] ";"
            if (r ~ /^E:/) emiterr(name, src, substr(r, 3)); else emit(name, src, r "\n")
        }
    }
    # ---- cast matrix: one file per destination with every source (a cast check never fails the probe)
    nk = split("int64 uint8 int32 bool ptr &int32 &&int8 &[int32] str Arr[int8:2]", KT, " ")
    split("i i i b p r r f f a", kcl, " ")
    for (d = 1; d <= nk; d++) {
        src = ""; want = ""
        for (s = 1; s <= nk; s++) {
            src = src (s > 1 ? "\n" : "") "cast " KT[d] ", " KT[s] ";"
            want = want castmodel(kcl[d], kcl[s]) "\n"
        }
        emit(sprintf("matrix_cast_%02d", d), src, want)
    }
}
