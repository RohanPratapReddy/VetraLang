# aggregate_model.awk : writes generated cases (NAME.src with NAME.want or NAME.err, NAME.flags) for probes/aggregate_probe.vtra from an awk model
# of the layout and typing rules of spec/level_one_c_semantics.md sections 2 to 4 (written from the specification, independent of the compiler).
# Variables: OUT (directory), SEED (fixed integer seed), COUNT (random struct tables, one file each).
# Families: random struct tables (offsets, size, alignment, slots), the enum underlying type grid, function pointer parameter counts, the conversion,
# cast and operator matrices over aggregate types, very wide and very deeply nested structs.
function rnd(n) { SEEDV = (SEEDV * 48271) % 2147483647; return int(SEEDV / 256) % n }
function emit(name, src, want,   f) { f = OUT "/" name ".src"; printf "%s", src > f; close(f); f = OUT "/" name ".want"; printf "%s", want > f; close(f) }
function emiterr(name, src, tag, line, msg,   f) {
    f = OUT "/" name ".src"; printf "%s", src > f; close(f)
    f = OUT "/" name ".err"; printf "[%s] %s (%s.src:%d)\n", tag, msg, name, line > f; close(f)
}
function rup(v, a) { return int((v + a - 1) / a) * a }
function ssize(k) { return (k == "uint8" || k == "bool" || k == "int8") ? 1 : (k == "int16" || k == "uint16") ? 2 : (k == "int32" || k == "uint32") ? 4 : 8 }
function sacc(k) { return (k == "uint8" || k == "bool") ? 1 : k == "int8" ? 2 : k == "uint16" ? 3 : k == "int16" ? 4 : k == "uint32" ? 5 : k == "int32" ? 6 : 7 }
# a type is an id: TXT spelling, SZ size, AL alignment
function mk(txt, sz, al,   id) { id = ++NT; TXT[id] = txt; SZ[id] = sz; AL[id] = al; return id }
function randfield(nprev, maxarr,   r, k, e, n) {
    r = rnd(14)
    if (r <= 5) { k = SC[1 + rnd(10)]; return mk(k, ssize(k), ssize(k)) }
    if (r == 6) return mk("&int32", 8, 8)
    if (r == 7) return mk("str", 16, 8)
    if (r == 8) return mk("&[int64]", 16, 8)
    if (r == 9) return mk("$fn(int64) -> int64", 8, 8)
    if (r == 10) { k = SC[1 + rnd(10)]; n = 1 + rnd(7); return mk("Arr[" k ":" n "]", n * ssize(k), ssize(k)) }
    if (r == 11 && nprev > 0) { e = SID[1 + rnd(nprev)]; return mk("S" e, SSZ[e], SAL[e]) }
    if (r == 12 && nprev > 0) { e = SID[1 + rnd(nprev)]; n = 1 + rnd(4); return mk("Arr[S" e ":" n "]", n * SSZ[e], SAL[e]) }
    e = 1 + rnd(3)
    return mk("E" e, (e == 1) ? 1 : (e == 2) ? 2 : 4, (e == 1) ? 1 : (e == 2) ? 2 : 4)
}
# the enum underlying type of discriminants min .. max (negative values read as signed); the model of OC-17
function under(min, max) {
    if (min < 0) return (min >= -128 && max <= 127) ? "int8" : (min >= -32768 && max <= 32767) ? "int16" : (min >= -2147483648 && max <= 2147483647) ? "int32" : "int64"
    return (max <= 255) ? "uint8" : (max <= 65535) ? "uint16" : (max <= 4294967295) ? "uint32" : "uint64"
}
function hex8(v,   s, i, d) {
    s = ""
    for (i = 0; i < 8; i++) { d = v % 16; s = substr("0123456789abcdef", d + 1, 1) s; v = int(v / 16) }
    return s
}
# the 16 digit hexadecimal two complement pattern of an integer between -2^32 and 2^53 (exact in awk doubles: the two halves are formed apart)
function hex16(v,   hi, lo) {
    if (v < 0) { hi = 4294967295; lo = 4294967296 + v }
    else { hi = int(v / 4294967296); lo = v - hi * 4294967296 }
    return hex8(hi) hex8(lo)
}
# the model of the conversion of a source into a destination: dst and src are class words
function convmodel(dc, dt, sc, st) {
    # classes: S struct, E enum, F function pointer, A array, I integer value, Z literal zero, N literal nonzero, L array literal, R typed pointer, P ptr
    if (dc != "S" && dc != "E" && dc != "F" && sc != "S" && sc != "E" && sc != "F" && sc != "L") return "other"
    if (sc == "L") return (dc == "A") ? "ok" : "E:E1000 type mismatch"
    if (dc == "F" && (st == dt || sc == "Z")) return "ok"
    if (dc != "F" && st == dt) return "ok"
    return "E:E1000 type mismatch"
}
BEGIN {
    SEEDV = SEED * 7919 + 1
    split("int8 int16 int32 int64 uint8 uint16 uint32 uint64 bool ptr", SC, " ")
    # ---- random struct tables
    for (file = 1; file <= COUNT; file++) {
        src = "$enum: E1 { A }\n$enum: E2 { A, B <- 300 }\n$enum: E3 { A <- 70000 }\n"; want = ""; nprev = 0; tail = ""
        for (s = 1; s <= 6; s++) {
            NT = 0; nf = 1 + rnd(7); off = 0; al = 1
            src = src "$struct:S" s " { "
            line = ""
            for (f = 1; f <= nf; f++) {
                t = randfield(nprev)
                off = rup(off, AL[t]); if (AL[t] > al) al = AL[t]
                src = src TXT[t] " f" f "; "
                line = line "f" f "=" off " "
                off = off + SZ[t]
            }
            sz = rup(off, al)
            src = src "}\n"
            SID[++nprev] = s; SSZ[s] = sz; SAL[s] = al
            tail = tail "offsets S" s ";\ntype S" s ";\n"
            want = want line "size=" sz " align=" al "\n"
            sl = int((sz + 7) / 8); if (sl < 1) sl = 1
            want = want "struct S" s " size=" sz " align=" al " slots=" sl " access=0\n"
        }
        emit(sprintf("table_random_%03d", file), src tail, want)
    }
    # ---- enum underlying type grid: discriminant sets with the boundaries of every type
    nb = split("0 1 127 128 255 256 32767 32768 65535 65536 2147483647 2147483648 4294967295 4294967296 -1 -127 -128 -129 -32768 -32769 -2147483648 -2147483649", BV, " ")
    for (i = 1; i <= nb; i++) {
        if (BV[i] == 0) continue
        src = "$enum: E { Z <- 0, V <- " BV[i] " }\ntype E;\nvariants E;\n"
        mn = (BV[i] < 0) ? BV[i] : 0; mx = (BV[i] < 0) ? 0 : BV[i]
        u = under(mn, mx)
        want = "enum E size=" ssize2(u) " align=" ssize2(u) " slots=1 access=" sacc(u) "\n"
        want = want "Z=0000000000000000 V=" hex16(BV[i]) " under=" u "\n"
        emit(sprintf("grid_enum_boundary_%02d", i), src, want)
    }
    # explicit underlying types with values at their limits
    ne = split("int8:-128:127 int16:-32768:32767 int32:-2147483648:2147483647 uint8:0:255 uint16:0:65535 uint32:0:4294967295", EX, " ")
    for (i = 1; i <= ne; i++) {
        split(EX[i], p, ":")
        src = "$enum: E : " p[1] " { Lo <- " p[2] ", Hi <- " p[3] " }\ntype E;\nvariants E;\n"
        want = "enum E size=" ssize2(p[1]) " align=" ssize2(p[1]) " slots=1 access=" sacc(p[1]) "\n"
        want = want "Lo=" hex16(p[2]) " Hi=" hex16(p[3]) " under=" p[1] "\n"
        emit(sprintf("grid_enum_explicit_%02d", i), src, want)
    }
    # an enum of 256 variants (the largest that stays uint8) and one of 257
    for (n = 256; n <= 257; n++) {
        src = "$enum: E { "; for (v = 0; v < n; v++) src = src "V" v ", "; src = src "}\ntype E;\n"
        u = under(0, n - 1)
        emit("grid_enum_" n "_variants", src, "enum E size=" ssize2(u) " align=" ssize2(u) " slots=1 access=" sacc(u) "\n")
    }
    # ---- function pointer parameter counts: one parameter per line so that the error line is the line of the 256th
    split("1 2 7 8 100 254 255", PC, " ")
    for (i = 1; i <= 7; i++) {
        n = PC[i]; src = "type $fn("; form = "$fn("
        for (k = 1; k <= n; k++) { src = src (k > 1 ? ", " : "") "int64"; form = form (k > 1 ? ", " : "") "int64" }
        src = src ") -> int64;\n"; form = form ") -> int64"
        emit(sprintf("grid_fnptr_params_%03d", n), src, form " size=8 align=8 slots=1 access=7\n")
    }
    src = "type $fn(\n"; for (k = 1; k <= 256; k++) src = src "    int64" (k < 256 ? "," : "") "\n"; src = src ");\n"
    emiterr("grid_fnptr_params_256", src, "ERR_BOOT_001", 257, "more than 255 parameters")
    # ---- very wide struct: 2000 int32 fields
    src = "$struct:W { "; line = ""
    for (k = 0; k < 2000; k++) { src = src "int32 f" k "; "; if (k < 3 || k > 1996) line = line "" }
    src = src "}\ntype W;\n"
    emit("grid_wide_struct_2000_fields", src, "struct W size=8000 align=4 slots=1000 access=0\n")
    # ---- deep nesting by value: the first struct is declared last in dependency, so the check of the first declaration walks the whole chain
    for (d = 1998; d <= 2000; d++) {
        src = "$struct:S" d " { S" (d - 1) " s; }\n"
        for (k = d - 1; k >= 1; k--) src = src "$struct:S" k " { S" (k - 1) " s; }\n"
        src = src "$struct:S0 { int64 a; }\n"
        if (d <= 1999) emit("grid_nesting_depth_" d, src "type S" d ";\n", "struct S" d " size=8 align=8 slots=1 access=0\n")
        else emiterr("grid_nesting_depth_" d, src, "ERR_BOOT_002", 2, "nesting too deep")
    }
    # ---- conversion matrix over aggregate types (each erroring pair is a case of its own)
    nd = split("S T E F FP FQ A3 A4 I", DN, " ")
    split("S S E E F F A A I", DC, " "); split("S T E F $fn(int64)->int64 $fn(int64)->uint64 Arr[int64:3] Arr[int64:4] int64", DT, " ")
    ns = 0
    for (i = 1; i <= nd; i++) { ns++; SN[ns] = "val " (DT[i] == "$fn(int64)->int64" ? "$fn(int64) -> int64" : DT[i] == "$fn(int64)->uint64" ? "$fn(int64) -> uint64" : DT[i]); SCL[ns] = DC[i]; STY[ns] = DT[i] }
    ns++; SN[ns] = "zero"; SCL[ns] = "Z"; STY[ns] = "zero"
    ns++; SN[ns] = "five"; SCL[ns] = "N"; STY[ns] = "five"
    ns++; SN[ns] = "items 3"; SCL[ns] = "L"; STY[ns] = "items"
    pre = "$struct:S { int64 a; }\n$struct:T { int64 a; }\n$enum: E { A, B }\n$enum: F { A, B }\n"
    for (d = 1; d <= nd; d++) {
        dtxt = (DT[d] == "$fn(int64)->int64" ? "$fn(int64) -> int64" : DT[d] == "$fn(int64)->uint64" ? "$fn(int64) -> uint64" : DT[d])
        for (s = 1; s <= ns; s++) {
            r = convmodel(DC[d], DT[d], SCL[s], STY[s])
            if (r == "other") continue
            if (SCL[s] == "L" && DC[d] == "A" && DT[d] == "Arr[int64:4]") { r = "E:array literal length does not match the array type" }
            name = sprintf("matrix_convert_%02d_%02d", d, s)
            src = pre "conv " dtxt ", " SN[s] ";\n"
            if (r == "ok") {
                shown = (SCL[s] == "Z") ? "lit" : (SCL[s] == "L") ? dtxt : (SCL[s] == "S") ? "struct " STY[s] : (SCL[s] == "E") ? "enum " STY[s] : (STY[s] ~ /^\$fn/) ? dtxt : STY[s]
                gsub(/->int64/, "-> int64", shown)
                emit(name, src, "ok " shown "\n")
            } else if (r ~ /^E:/) {
                msg = substr(r, 3); emiterr(name, src, "ERR_BOOT_001", 5, msg)
            }
        }
    }
}
function ssize2(k) { return ssize(k) }
