# oracle/sum_model.awk : the independent model of the layout of payload enums (semantics 2.2) and of the limits of the type part. It writes probe cases
# (NAME.src with NAME.want or NAME.err) into the directory OUT; no compiler is involved: every expected line is computed here.
# Usage: awk -f sum_model.awk -v OUT=DIR -v SEED=N -v COUNT=N /dev/null
# Layout rule: the tag is a uint32 at offset 0; the payload of a variant starts at offset 8 and its fields follow the struct rule (natural alignment,
# declaration order, offsets counted from the start of the object); the variants overlap; size = 8 + roundup(largest payload size, 8) = roundup(largest
# end offset, 8); alignment 8; slots = ceil(size / 8).

function rnd(n) { SEEDV = (SEEDV * 48271) % 2147483647; return SEEDV % n }
function round(v, a) { return int((v + a - 1) / a) * a }
function emit(name, src, want) { printf "%s", src > (OUT "/" name ".src"); printf "%s", want > (OUT "/" name ".want") }
function emiterr(name, src, tag, line, msg) { printf "%s", src > (OUT "/" name ".src"); printf "[%s] %s (%s.src:%s)\n", tag, msg, name, line > (OUT "/" name ".err") }

# the pool of field types: spelling, size, alignment
function pool() {
    n = 0
    n++; TS[n] = "int8";        TZ[n] = 1;  TA[n] = 1
    n++; TS[n] = "uint8";       TZ[n] = 1;  TA[n] = 1
    n++; TS[n] = "int16";       TZ[n] = 2;  TA[n] = 2
    n++; TS[n] = "uint16";      TZ[n] = 2;  TA[n] = 2
    n++; TS[n] = "int32";       TZ[n] = 4;  TA[n] = 4
    n++; TS[n] = "uint32";      TZ[n] = 4;  TA[n] = 4
    n++; TS[n] = "int64";       TZ[n] = 8;  TA[n] = 8
    n++; TS[n] = "uint64";      TZ[n] = 8;  TA[n] = 8
    n++; TS[n] = "bool";        TZ[n] = 1;  TA[n] = 1
    n++; TS[n] = "ptr";         TZ[n] = 8;  TA[n] = 8
    n++; TS[n] = "&int16";      TZ[n] = 8;  TA[n] = 8
    n++; TS[n] = "&Inn";        TZ[n] = 8;  TA[n] = 8
    n++; TS[n] = "str";         TZ[n] = 16; TA[n] = 8
    n++; TS[n] = "&[int8]";     TZ[n] = 16; TA[n] = 8
    n++; TS[n] = "$fn(int64) -> int64"; TZ[n] = 8; TA[n] = 8
    n++; TS[n] = "Sa";          TZ[n] = 16; TA[n] = 8
    n++; TS[n] = "Sb";          TZ[n] = 8;  TA[n] = 4
    n++; TS[n] = "Sc";          TZ[n] = 1;  TA[n] = 1
    n++; TS[n] = "Sd";          TZ[n] = 4;  TA[n] = 2
    n++; TS[n] = "Fe";          TZ[n] = 1;  TA[n] = 1
    n++; TS[n] = "Inn";         TZ[n] = 16; TA[n] = 8
    n++; TS[n] = "Arr[int16:3]"; TZ[n] = 6; TA[n] = 2
    n++; TS[n] = "Arr[Sb:2]";   TZ[n] = 16; TA[n] = 4
    n++; TS[n] = "Arr[uint8:7]"; TZ[n] = 7; TA[n] = 1
    n++; TS[n] = "Arr[Inn:2]";  TZ[n] = 32; TA[n] = 8
    NT = n
}

# the declarations every case may need; PREFIX is written before the enum under test or after it
function prefix() {
    return "$struct:Sa { int8 a; int64 b; }\n$struct:Sb { int32 x; int32 y; }\n$struct:Sc { uint8 a; }\n$struct:Sd { int16 a; int8 b; }\n$enum: Fe { P, Q }\n$enum: Inn { N0, N1(int32, int8) }\n"
}
function prefix_lines() { return 6 }

# one variant: kind 0 unit, 1 tuple, 2 named; fields are the pool indexes in FT[1..count]
function variant_text(v, name, kind, count,    k, s) {
    if (kind == 0) return name
    if (kind == 1) { s = name "("; for (k = 1; k <= count; k++) s = s (k > 1 ? ", " : "") TS[FT[v, k]]; return s ")" }
    s = name " { "; for (k = 1; k <= count; k++) s = s TS[FT[v, k]] " f" (k - 1) "; "; return s "}"
}

# lays out the variants VK[1..nv], VC[1..nv] and returns the expected text of the layout statement; SIZE_OUT is the size
function layout_text(name, nv,    v, k, off, top, out, line) {
    top = 8; out = ""
    for (v = 1; v <= nv; v++) {
        line = "V" (v - 1) " tag=" (v - 1) " shape=" VK[v] " fields=" VC[v]
        off = 8
        for (k = 1; k <= VC[v]; k++) {
            off = round(off, TA[FT[v, k]])
            line = line " " (VK[v] == 1 ? (k - 1) : "f" (k - 1)) "=" off
            off += TZ[FT[v, k]]
        }
        if (off > top) top = off
        out = out line "\n"
    }
    SIZE_OUT = round(top, 8)
    return out
}

function body_text(nv,    v, s) {
    s = ""
    for (v = 1; v <= nv; v++) s = s (v > 1 ? ", " : "") variant_text(v, "V" (v - 1), VK[v], VC[v])
    return s
}

function whole_want(name, nv,    t) {
    t = layout_text(name, nv)
    return "sum " name " size=" SIZE_OUT " align=8 slots=" (SIZE_OUT / 8) " access=0\n" t "size=" SIZE_OUT " align=8 slots=" (SIZE_OUT / 8) "\n"
}

BEGIN {
    if (OUT == "") { print "sum_model: OUT is not set" > "/dev/stderr"; exit 1 }
    SEEDV = (SEED + 0 > 0 ? SEED + 0 : 1) * 7919 + 17
    pool()
    if (STEP + 0 < 1) STEP = 1
    # ---- random variant tables: 1 to 8 variants, each unit, tuple or named with 1 to 5 fields; the declarations are written before or after the enum
    for (c = 1; c <= COUNT; c++) {
        nv = 1 + rnd(8); payload = 0
        for (v = 1; v <= nv; v++) {
            VK[v] = rnd(3); VC[v] = (VK[v] == 0) ? 0 : 1 + rnd(5)
            for (k = 1; k <= VC[v]; k++) FT[v, k] = 1 + rnd(NT)
            if (VK[v] != 0) payload = 1
        }
        if (!payload) { VK[nv] = 1; VC[nv] = 1; FT[nv, 1] = 1 + rnd(NT) }
        text = "$enum: Rnd { " body_text(nv) " }\n"
        if (rnd(2) == 0) src = prefix() text; else src = text prefix()
        src = src "type Rnd;\nlayout Rnd;\n"
        emit(sprintf("random_table_%03d", c), src, whole_want("Rnd", nv))
    }
    # ---- every field type alone after one byte, and every ordered pair of field types
    for (i = 1; i <= NT; i += STEP) {
        nv = 2; VK[1] = 0; VC[1] = 0; VK[2] = 1; VC[2] = 2; FT[2, 1] = 1; FT[2, 2] = i
        src = prefix() "$enum: One { " body_text(nv) " }\ntype One;\nlayout One;\n"
        emit(sprintf("grid_after_a_byte_%02d", i), src, whole_want("One", nv))
    }
    for (i = 1; i <= NT; i += STEP) for (j = 1; j <= NT; j += STEP) {
        nv = 2; VK[1] = 2; VC[1] = 2; FT[1, 1] = i; FT[1, 2] = j; VK[2] = 1; VC[2] = 1; FT[2, 1] = j
        src = text = ""
        text = "$enum: Duo { " body_text(nv) " }\n"
        src = prefix() text "layout Duo;\n"
        w = whole_want("Duo", nv); sub(/^[^\n]*\n/, "", w)
        emit(sprintf("grid_pair_%02d_%02d", i, j), src, w)
    }
    # ---- limits of the variant count: 255 variants, 256 variants (not registered: the declaration is left to the main pass)
    for (n = 255; n <= 256; n++) {
        src = "$enum: E {\n"; w = ""
        for (v = 0; v < n; v++) { src = src "    V" v "(int64),\n"; w = w "V" v " tag=" v " shape=1 fields=1 0=8\n" }
        src = src "}\nlayout E;\n"
        if (n == 255) emit("limit_variants_255", src, w "size=16 align=8 slots=2\n")
        else emiterr("limit_variants_256", src, "ERR_BOOT_001", n + 3, "unknown type name")
    }
    # ---- limits of the field count of one variant: 255 tuple fields, 256 (not registered), 255 named fields
    for (n = 255; n <= 256; n++) {
        src = "$enum: E { A("; w = "A tag=0 shape=1 fields=" n
        for (k = 0; k < n; k++) { src = src (k > 0 ? ", " : "") "int8"; w = w " " k "=" (8 + k) }
        src = src ") }\nlayout E;\n"; sz = round(8 + n, 8)
        if (n == 255) emit("limit_tuple_fields_255", src, w "\nsize=" sz " align=8 slots=" (sz / 8) "\n")
        else emiterr("limit_tuple_fields_256", src, "ERR_BOOT_001", 2, "unknown type name")
    }
    src = "$enum: E { A { "; w = "A tag=0 shape=2 fields=255"
    for (k = 0; k < 255; k++) { src = src "int16 f" k "; "; w = w " f" k "=" (8 + 2 * k) }
    src = src "} }\nlayout E;\n"; sz = round(8 + 2 * 255, 8)
    emit("limit_named_fields_255", src, w "\nsize=" sz " align=8 slots=" (sz / 8) "\n")
    # ---- deep nesting by value: the outermost enum is declared first, so its check walks the whole chain (one level per enum, limit 2000)
    for (d = 1998; d <= 2000; d++) {
        src = "$enum: E" d " { A(E" (d - 1) ") }\n"
        for (k = d - 1; k >= 1; k--) src = src "$enum: E" k " { A(E" (k - 1) ") }\n"
        src = src "$enum: E0 { A(int64) }\n"
        if (d <= 1999) emit("grid_nesting_depth_" d, src "type E" d ";\n", "sum E" d " size=" (16 + 8 * d) " align=8 slots=" (2 + d) " access=0\n")
        else emiterr("grid_nesting_depth_" d, src, "ERR_BOOT_002", 2, "nesting too deep")
    }
    # ---- the object size limit: the payload of one array field of uint8, from the largest allowed length upwards
    split("4294967272 4294967279 4294967280 4294967281 4294967287 4294967288 4294967295", LEN, " ")
    for (i = 1; i <= 7; i++) {
        top = 8 + LEN[i]; sz = round(top, 8)
        src = "$enum: E { A(Arr[uint8:" LEN[i] "]), B }\ntype E;\n"
        if (sz <= 4294967295) emit("limit_object_size_" LEN[i], src, "sum E size=" sz " align=8 slots=" int((sz + 7) / 8) " access=0\n")
        else emiterr("limit_object_size_" LEN[i], src, "ERR_BOOT_001", 1, "E1044 enum is larger than the maximum object size")
    }
}
