# u_sixty_four.awk : exact 64-bit integer arithmetic for awk (awk doubles are not exact beyond 2^53).
# Values are 16-digit lowercase hex strings (the two's complement bit pattern). Works in gawk, mawk and POSIX awk.
# No awk feature beyond POSIX is used; all intermediate numbers stay below 2^48.
function u_init(   i, j, k, x, y, a, b, r, c, bit) {
    if (U_INIT) return
    U_INIT = 1
    U_HD = "0123456789abcdef"
    for (i = 0; i < 16; i++) {
        U_HV[substr(U_HD, i + 1, 1)] = i
        U_BIN[substr(U_HD, i + 1, 1)] = (int(i / 8) % 2) "" (int(i / 4) % 2) "" (int(i / 2) % 2) "" (i % 2)
        for (j = 0; j < 16; j++) {
            r = 0; c = 1
            for (k = 0; k < 4; k++) { a = int(i / c) % 2; b = int(j / c) % 2; if (a && b) r += c; c *= 2 }
            U_AND[i, j] = r
            U_OR[i, j] = i + j - r
            U_XOR[i, j] = i + j - 2 * r
        }
    }
    for (i = 0; i < 16; i++) U_BH[U_BIN[substr(U_HD, i + 1, 1)]] = substr(U_HD, i + 1, 1)
}
function u_limbs(h, L,   i) { for (i = 1; i <= 4; i++) L[i] = U_HV[substr(h, 20 - 4 * i, 1)] + 16 * U_HV[substr(h, 19 - 4 * i, 1)] + 256 * U_HV[substr(h, 18 - 4 * i, 1)] + 4096 * U_HV[substr(h, 17 - 4 * i, 1)] }
function u_h16(n) { return substr(U_HD, int(n / 4096) % 16 + 1, 1) substr(U_HD, int(n / 256) % 16 + 1, 1) substr(U_HD, int(n / 16) % 16 + 1, 1) substr(U_HD, n % 16 + 1, 1) }
function u_unlimbs(L) { return u_h16(L[4]) u_h16(L[3]) u_h16(L[2]) u_h16(L[1]) }
function u_from(n,   h) { u_init(); h = ""; while (length(h) < 16) { h = substr(U_HD, n % 16 + 1, 1) h; n = int(n / 16) } return h }
function u_add(a, b,   A, B, i, c, s) { u_init(); u_limbs(a, A); u_limbs(b, B); c = 0
    for (i = 1; i <= 4; i++) { s = A[i] + B[i] + c; c = (s >= 65536) ? 1 : 0; A[i] = s - 65536 * c }
    return u_unlimbs(A) }
function u_not(a,   i, r) { u_init(); r = ""; for (i = 1; i <= 16; i++) r = r substr(U_HD, 16 - U_HV[substr(a, i, 1)], 1); return r }
function u_neg(a) { return u_add(u_not(a), "0000000000000001") }
function u_sub(a, b) { return u_add(a, u_neg(b)) }
function u_and(a, b,   i, r) { u_init(); r = ""; for (i = 1; i <= 16; i++) r = r substr(U_HD, U_AND[U_HV[substr(a, i, 1)], U_HV[substr(b, i, 1)]] + 1, 1); return r }
function u_or(a, b,   i, r) { u_init(); r = ""; for (i = 1; i <= 16; i++) r = r substr(U_HD, U_OR[U_HV[substr(a, i, 1)], U_HV[substr(b, i, 1)]] + 1, 1); return r }
function u_xor(a, b,   i, r) { u_init(); r = ""; for (i = 1; i <= 16; i++) r = r substr(U_HD, U_XOR[U_HV[substr(a, i, 1)], U_HV[substr(b, i, 1)]] + 1, 1); return r }
function u_mul(a, b,   A, B, C, i, j, c, s) { u_init(); u_limbs(a, A); u_limbs(b, B)
    for (i = 1; i <= 4; i++) C[i] = 0
    for (i = 1; i <= 4; i++) for (j = 1; i + j <= 5; j++) C[i + j - 1] += A[i] * B[j]
    c = 0
    for (i = 1; i <= 4; i++) { s = C[i] + c; c = int(s / 65536); C[i] = s - 65536 * c }
    return u_unlimbs(C) }
function u_bin(a,   i, r) { u_init(); r = ""; for (i = 1; i <= 16; i++) r = r U_BIN[substr(a, i, 1)]; return r }
function u_unbin(b,   i, r) { r = ""; for (i = 1; i <= 64; i += 4) r = r U_BH[substr(b, i, 4)]; return r }
function u_zeros(n,   z) { z = ""; while (n-- > 0) z = z "0"; return z }
function u_shl(a, n,   b) { n = n % 64; b = u_bin(a); return u_unbin(substr(b, n + 1) u_zeros(n)) }
function u_shr(a, n,   b) { n = n % 64; b = u_bin(a); return u_unbin(u_zeros(n) substr(b, 1, 64 - n)) }
function u_sar(a, n,   b, s, f) { n = n % 64; b = u_bin(a); s = substr(b, 1, 1); f = ""; while (length(f) < n) f = f s; return u_unbin(f substr(b, 1, 64 - n)) }
function u_ult(a, b) { return a < b }                       # same-length lowercase hex: string order == numeric order
function u_neg_p(a) { return substr(a, 1, 1) ~ /[89a-f]/ }  # sign bit set
function u_slt(a, b) { if (u_neg_p(a) != u_neg_p(b)) return u_neg_p(a) ? 1 : 0; return a < b }
function u_iszero(a) { return a == "0000000000000000" }
# unsigned divide: sets U_Q, U_R (hex)
function u_udivmod(a, b,   A, B, R, bits, i, c, bit, ge, j, br, q) {
    u_init(); u_limbs(b, B); bits = u_bin(a); q = ""
    for (j = 1; j <= 4; j++) R[j] = 0
    for (i = 1; i <= 64; i++) {
        c = 0
        for (j = 1; j <= 4; j++) { R[j] = R[j] * 2 + c; c = (R[j] >= 65536) ? 1 : 0; if (c) R[j] -= 65536 }
        R[1] += substr(bits, i, 1)
        ge = c
        if (!ge) { ge = 1; for (j = 4; j >= 1; j--) { if (R[j] > B[j]) break; if (R[j] < B[j]) { ge = 0; break } } }
        if (ge) { br = 0; for (j = 1; j <= 4; j++) { R[j] = R[j] - B[j] - br; br = (R[j] < 0) ? 1 : 0; if (br) R[j] += 65536 } q = q "1" } else q = q "0"
    }
    U_Q = u_unbin(q); U_R = u_unlimbs(R)
}
# signed FLOOR division and floored modulo (sign of the divisor); b must be nonzero and not (INT64_MIN, -1). Sets U_Q, U_R.
function u_sfloor(a, b,   sa, sb, ua, ub, q, r) {
    sa = u_neg_p(a); sb = u_neg_p(b)
    ua = sa ? u_neg(a) : a; ub = sb ? u_neg(b) : b
    u_udivmod(ua, ub); q = U_Q; r = U_R
    if (sa != sb) q = u_neg(q)
    if (sa) r = u_neg(r)
    if (!u_iszero(r) && (u_neg_p(r) != sb)) { q = u_sub(q, "0000000000000001"); r = u_add(r, b) }
    U_Q = q; U_R = r
}
# unsigned decimal string of a hex value
function u_udec(a,   L, i, rem, s, q, out, nz) {
    u_init(); u_limbs(a, L); out = ""
    do {
        rem = 0; nz = 0
        for (i = 4; i >= 1; i--) { s = rem * 65536 + L[i]; q = int(s / 10000); rem = s - q * 10000; L[i] = q; if (q) nz = 1 }
        if (nz) out = sprintf("%04d", rem) out; else out = rem "" out
    } while (nz)
    return out
}
function u_sdec(a) { if (u_neg_p(a)) return "-" u_udec(u_neg(a)); return u_udec(a) }
# parse a decimal string with optional leading '-' (wraps modulo 2^64)
function u_parse(s,   neg, i, h, d) {
    u_init(); neg = 0; if (substr(s, 1, 1) == "-") { neg = 1; s = substr(s, 2) }
    h = u_from(0)
    for (i = 1; i <= length(s); i++) { h = u_mul(h, u_from(10)); h = u_add(h, u_from(substr(s, i, 1) + 0)) }
    return neg ? u_neg(h) : h
}
# seeded PRNG (64-bit LCG, Knuth MMIX constants); state is a hex value in U_RS
function u_seed(n) { U_RS = u_from(n) }
function u_rand() { U_RS = u_add(u_mul(U_RS, "5851f42d4c957f2d"), "14057b7ef767814f"); return U_RS }
