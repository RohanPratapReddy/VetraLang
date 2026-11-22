# filtdata.awk -v kind=K -v n=N : n bytes of branch heavy data for the xz filter K (delta x86 arm thumb ppc sparc ia64 arm64 riscv; any other kind: random); the input of xz_filters.sh and of the fixtures of xz_filters.vtra.
function lcg() { x = (x * 1664525 + 1013904223) % 4294967296; return x }
function rb() { return int(lcg() / 16777216) }
function emit(v) { out[len++] = v }
function setbit(blk, pos, v,   by, bt, cur) { by = int(pos / 8); bt = pos % 8; cur = int(blk[by] / 2^bt) % 2; if (cur != v) blk[by] += (v ? 1 : -1) * 2^bt }
BEGIN {
    x = 777; len = 0
    if (kind == "delta") { for (i = 0; i < n; i++) emit((i * 3 + (rb() % 4)) % 256) }
    else if (kind == "x86") {
        while (len < n) {
            r = rb() % 8
            if (r == 0) { emit(232 + rb() % 2); emit(rb()); emit(rb() % 16); emit(rb() % 2 ? 0 : 255); emit(rb() % 2 ? 0 : 255) }
            else if (r == 1) { emit(232); emit(rb()); emit(rb()); emit(rb()); emit(0) }
            else if (r == 2) { emit(233); emit(rb()); emit(rb()); emit(255); emit(255) }
            else emit(rb())
        }
    }
    else if (kind == "arm") { while (len < n) { if (rb() % 3 == 0) { emit(rb()); emit(rb()); emit(rb()); emit(235) } else { emit(rb()); emit(rb()); emit(rb()); emit(rb()) } } }
    else if (kind == "thumb") { while (len < n) { if (rb() % 3 == 0) { emit(rb()); emit(240 + rb() % 8); emit(rb()); emit(248 + rb() % 8) } else { emit(rb()); emit(rb()) } } }
    else if (kind == "ppc") { while (len < n) { if (rb() % 3 == 0) { b0 = 72 + rb() % 4; emit(b0); emit(rb()); emit(rb()); emit(rb() - rb() % 4 + 0) ; } else { emit(rb()); emit(rb()); emit(rb()); emit(rb()) } } }
    else if (kind == "sparc") { while (len < n) { r = rb() % 4; if (r == 0) { emit(64); emit(rb() % 64); emit(rb()); emit(rb()) } else if (r == 1) { emit(127); emit(192 + rb() % 64); emit(rb()); emit(rb()) } else { emit(rb()); emit(rb()); emit(rb()); emit(rb()) } } }
    else if (kind == "ia64") {
        split("16 17 18 19 22 23 24 25 28 29", T, " ")
        mk[16] = 4; mk[17] = 4; mk[18] = 6; mk[19] = 6; mk[22] = 7; mk[23] = 7; mk[24] = 4; mk[25] = 4; mk[28] = 4; mk[29] = 4
        while (len < n) {
            for (j = 0; j < 16; j++) blk[j] = rb()
            if (rb() % 4 != 0) {
                t = T[rb() % 10 + 1] + 0; blk[0] = int(blk[0] / 32) * 32 + t; m = mk[t]
                for (s = 0; s < 3; s++) if (int(m / 2^s) % 2) { bp = 5 + 41 * s; setbit(blk, bp + 37, 1); setbit(blk, bp + 38, 0); setbit(blk, bp + 39, 1); setbit(blk, bp + 40, 0); setbit(blk, bp + 9, 0); setbit(blk, bp + 10, 0); setbit(blk, bp + 11, 0) }
            }
            for (j = 0; j < 16; j++) emit(blk[j])
        }
    }
    else if (kind == "arm64") { while (len < n) { r = rb() % 4; if (r == 0) { emit(rb()); emit(rb()); emit(rb()); emit(148 + rb() % 4) } else if (r == 1) { emit(rb()); emit(rb()); emit(rb() % 4 == 0 ? 0 : 255 - rb() % 4); emit(144 + 32 * (rb() % 4)) } else { emit(rb()); emit(rb()); emit(rb()); emit(rb()) } } }
    else if (kind == "riscv") {
        while (len < n) {
            r = rb() % 6
            if (r == 0) { emit(239); emit((rb() % 16) * 2 + 16 * (rb() % 16) - 16 * (rb() % 16) + 0); emit(rb()); emit(rb()) ; }
            else if (r == 1) { emit(151 + 0); emit(rb()); emit(rb()); emit(rb()); emit(rb()); emit(rb()); emit(rb()); emit(rb()) }
            else if (r == 2) { emit(23 + 128 * (rb() % 2)); emit(rb() % 16 * 16 + 0); emit(rb()); emit(rb()); emit(103); emit(rb() % 16 * 16 + 0); emit(rb()); emit(rb()) }
            else { emit(rb()); emit(rb()) }
        }
    }
    else { for (i = 0; i < n; i++) emit(rb()) }
    for (i = 0; i < n; i++) printf "%c", out[i]
}
