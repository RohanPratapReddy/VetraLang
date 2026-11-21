# oracle.awk : independent reference implementations used by the generators of tests/stdlib/support/text (gawk with -M, arbitrary precision integers).
# Every function works on a byte array b[0..n-1] of integers 0..255. None of this is shared with the Vetra code under test.
function xand(a, b) { return and(a, b) }
function bytes_text(s, b,    i, n) { n = length(s); for (i = 0; i < n; i++) b[i] = ord[substr(s, i + 1, 1)]; return n }
function bytes_pattern(n, b,    i) { for (i = 0; i < n; i++) b[i] = (i * 7 + 3) % 256; return n }
function init_ord(    i) { for (i = 1; i < 256; i++) ord[sprintf("%c", i)] = i }
function hex(v, d,    s) { s = sprintf("%x", v); while (length(s) < d) s = "0" s; return s }
function fnv32(b, n,    i, h) { h = 2166136261; for (i = 0; i < n; i++) { h = xor(h, b[i]); h = (h * 16777619) % 4294967296 } return h }
function fnv64(b, n,    i, h) { h = 14695981039346656037; for (i = 0; i < n; i++) { h = xor(h, b[i]); h = (h * 1099511628211) % 18446744073709551616 } return h }
function adler32(b, n,    i, x, y) { x = 1; y = 0; for (i = 0; i < n; i++) { x = (x + b[i]) % 65521; y = (y + x) % 65521 } return y * 65536 + x }
function reflect(v, w,    r, i) { r = 0; for (i = 0; i < w; i++) { r = r * 2 + (rshift(v, i) % 2) } return r }
# crc(width, poly, init, refin, refout, xorout, b, n): the Rocksoft model, one bit at a time
function crc(w, poly, init, refin, refout, xorout, b, n,    mask, reg, i, k, byte, top, inbit) {
    mask = 2 ^ w - 1; reg = init % (mask + 1)
    for (i = 0; i < n; i++) {
        byte = b[i]; if (refin) byte = reflect(byte, 8)
        for (k = 7; k >= 0; k--) {
            top = rshift(reg, w - 1) % 2; inbit = rshift(byte, k) % 2
            reg = (reg * 2) % (mask + 1)
            if (xor(top, inbit)) reg = xor(reg, poly)
        }
    }
    if (refout) reg = reflect(reg, w)
    return xor(reg, xorout)
}
function rotl32(x, r) { return ((x * 2 ^ r) % 4294967296) + int(x / 2 ^ (32 - r)) }
function murmur32(b, n, seed,    h, k, i, nb, t, r) {
    h = seed; nb = int(n / 4)
    for (i = 0; i < nb; i++) {
        k = b[4*i] + b[4*i+1] * 256 + b[4*i+2] * 65536 + b[4*i+3] * 16777216
        k = (k * 3432918353) % 4294967296; k = rotl32(k, 15); k = (k * 461845907) % 4294967296
        h = xor(h, k); h = rotl32(h, 13); h = (h * 5 + 3864292196) % 4294967296
    }
    k = 0; t = nb * 4; r = n % 4
    if (r >= 3) k = xor(k, b[t+2] * 65536)
    if (r >= 2) k = xor(k, b[t+1] * 256)
    if (r >= 1) { k = xor(k, b[t]); k = (k * 3432918353) % 4294967296; k = rotl32(k, 15); k = (k * 461845907) % 4294967296; h = xor(h, k) }
    h = xor(h, n)
    h = xor(h, int(h / 65536)); h = (h * 2246822507) % 4294967296; h = xor(h, int(h / 8192)); h = (h * 3266489909) % 4294967296; h = xor(h, int(h / 65536))
    return h
}
# jump(key, n): the reference algorithm with double precision arithmetic (gawk -M rounds to 53 bits like a double)
function jump(key, n,    b, j, k, q) {
    b = -1; j = 0; k = key
    while (j < n) {
        b = j
        k = (k * 2862933555777941757 + 1) % 18446744073709551616
        q = rshift(k, 33) + 1
        j = int((b + 1) * (2147483648 / q))
    }
    return b
}
function X(s) { return strtonum(s) }
# ---- base conversion oracles (arbitrary precision integers)
function b58enc(b, n,    alpha, zeros, v, i, s, r) {
    alpha = "123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz"
    zeros = 0; while (zeros < n && b[zeros] == 0) zeros++
    v = 0; for (i = zeros; i < n; i++) v = v * 256 + b[i]
    s = ""; while (v > 0) { r = v % 58; s = substr(alpha, r + 1, 1) s; v = (v - r) / 58 }
    for (i = 0; i < zeros; i++) s = "1" s
    return s
}
# 4 byte groups to 5 digits; adobe: digits are chr(33 + d), z for a zero group; else the RFC 1924 alphabet
function a85enc(b, n, adobe,    alpha, i, k, rem, v, d, s, keep, j) {
    alpha = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz!#$%&()*+-;<=>?@^_`{|}~"
    s = ""
    for (i = 0; i < n; i += 4) {
        rem = n - i; v = 0
        for (k = 0; k < 4; k++) v = v * 256 + (k < rem ? b[i + k] : 0)
        if (adobe && rem >= 4 && v == 0) { s = s "z"; continue }
        for (k = 4; k >= 0; k--) { d[k] = v % 85; v = (v - d[k]) / 85 }
        keep = (rem < 4 ? rem + 1 : 5)
        for (k = 0; k < keep; k++) s = s (adobe ? sprintf("%c", 33 + d[k]) : substr(alpha, d[k] + 1, 1))
    }
    return adobe ? "<~" s "~>" : s
}
# ---- UTF-8 classification from the table of well formed sequences (Unicode 15.1, Table 3-7): rows lo0 hi0 lo1 hi1 lo2 hi2 lo3 hi3 (-1: no such byte)
function utf8_init(    r) {
    nrow = 0
    row("194 223 128 191 -1 -1 -1 -1"); row("224 224 160 191 128 191 -1 -1"); row("225 236 128 191 128 191 -1 -1"); row("237 237 128 159 128 191 -1 -1")
    row("238 239 128 191 128 191 -1 -1"); row("240 240 144 191 128 191 128 191"); row("241 243 128 191 128 191 128 191"); row("244 244 128 143 128 191 128 191")
}
function row(s,    a) { split(s, a, " "); nrow++; for (i = 1; i <= 8; i++) T[nrow, i] = a[i] + 0 }
# utf8_class(b, n, at): sets U_status (0 valid, 1 ill formed, 2 incomplete) and U_len (bytes of the scalar or of the maximal subpart)
function utf8_class(b, n, at,    r, k, best, cur, full, need, ok) {
    if (b[at] < 128) { U_status = 0; U_len = 1; return }
    best = 0; U_status = 1; U_len = 1
    for (r = 1; r <= nrow; r++) {
        if (b[at] < T[r, 1] || b[at] > T[r, 2]) continue
        need = (T[r, 5] < 0) ? 2 : ((T[r, 7] < 0) ? 3 : 4)
        cur = 1
        for (k = 1; k < need; k++) {
            if (at + k >= n) { if (cur > best) { best = cur; U_status = 2 } break }
            if (b[at + k] < T[r, 2 * k + 1] || b[at + k] > T[r, 2 * k + 2]) { if (cur > best) { best = cur; U_status = 1 } break }
            cur++
        }
        if (k == need) { U_status = 0; U_len = need; return }
        U_len = best
    }
    if (best == 0) { U_status = 1; U_len = 1 }
}
# ---- floating point oracles (plain gawk, doubles; do not run these under -M: its numbers are not subnormal aware)
# mk(m, e): m * 2^e for an integer m below 2^53, by exact repeated doubling or halving
function mk(m, e,    v, k) { v = m + 0; if (e > 0) { for (k = 0; k < e; k++) v = v * 2 } else { for (k = 0; k < -e; k++) v = v / 2 } return v }
# value of a binary64 given by sign, biased exponent and 52 bit fraction
function dval(sign, bexp, frac,    v) {
    if (bexp == 0) v = mk(frac, -1074); else v = mk(frac + 4503599627370496, bexp - 1075)
    return sign ? -v : v
}
# shortest(v): the smallest p >= 1 whose %.{p-1}e text reads back as v, and that text
function shortest(v,    p, s) {
    for (p = 1; p <= 17; p++) { s = sprintf("%." (p - 1) "e", v); if ((s + 0) == v) return s }
    return s
}
# hexf2bits(s): the bit pattern (as a decimal string of a 64 bit value, plain gawk cannot hold it exactly: returned as "sign bexp frac" numbers) of a glibc %a text
function hexf2parts(s, parts,    neg, mant, e, i, c, lead, frac, digits, nd, p, ex, fr) {
    neg = 0; if (substr(s, 1, 1) == "-") { neg = 1; s = substr(s, 2) }
    sub(/^0x/, "", s)
    p = index(s, "p"); ex = substr(s, p + 1) + 0; mant = substr(s, 1, p - 1)
    lead = substr(mant, 1, 1) + 0; frac = substr(mant, 3)
    while (length(frac) < 13) frac = frac "0"
    fr = 0; for (i = 1; i <= 13; i++) { c = index("0123456789abcdef", substr(frac, i, 1)) - 1; fr = fr * 16 + c }
    parts["neg"] = neg
    if (lead == 0 && fr == 0) { parts["bexp"] = 0; parts["frac"] = 0 }
    else if (lead == 0) { parts["bexp"] = 0; parts["frac"] = fr }
    else { parts["bexp"] = ex + 1023; parts["frac"] = fr }
}
