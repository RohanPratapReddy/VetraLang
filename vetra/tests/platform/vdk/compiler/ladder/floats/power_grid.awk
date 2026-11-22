# power_grid.awk : the oracle of the float power with an integer exponent (docs/conventions/constants,notations-and-operators.md 15.10.1), POSIX awk.
# Usage: awk -v mode=src|hex -v width=double|single -f power_grid.awk
#   mode=src   writes a Vetra program ($lang: 6) that stores base ** exponent for every pair of the grid into a buffer and writes the buffer to standard output
#   mode=hex   writes the bytes that program must produce (hexadecimal, no separators) computed here with awk doubles, replaying the algorithm of 15.10.1
#              exactly: m = |n| as unsigned, r = 1.0, b = x, while (m != 0) { if (m & 1) r = r * b; m = m >> 1; if (m != 0) b = b * b }, 1.0 / r for n < 0;
#              every product is one IEEE rounding (a double, or a single: the exact product of two singles fits a double and is then rounded to single, the
#              reciprocal is the double quotient rounded to single, which is innocuous because a double has more than 2p + 2 bits)
# The exponent of pair i is written as a literal (i mod 3 = 0), as an int64 variable (1) or as an int32 variable (2) so that every exponent kind of the row set is used;
# no pair has a zero or infinite base and no result is NaN, so the bit pattern of every result is defined by the replay alone.
function pow2(k,   r, i) { r = 1; if (k >= 0) { for (i = 0; i < k; i++) r *= 2 } else { for (i = 0; i < -k; i++) r /= 2 } return r }
function isinf(x) { return x > 1.7976931348623157e308 || x < -1.7976931348623157e308 }
# round the finite or infinite double x to the nearest single (ties to even); results above the single range are infinite
function rs(x,   s, a, e, m, ulp, q, f, d) {
    if (x == 0 || isinf(x)) return x
    s = 1; a = x; if (a < 0) { s = -1; a = -a }
    if (a >= 3.4028235677973366e38) return s * INF
    e = 0; m = a
    while (m >= 2) { m /= 2; e++ }
    while (m < 1) { m *= 2; e-- }
    ulp = (e < -126) ? pow2(-149) : pow2(e - 23)
    q = a / ulp; f = int(q); d = q - f
    if (d > 0.5 || (d == 0.5 && f % 2 == 1)) f++
    return s * f * ulp
}
function mul(a, b,   p) { p = a * b; return (width == "single") ? rs(p) : p }
function power(x, n,   neg, m, r, b) {
    neg = (n < 0); m = neg ? -n : n
    r = 1.0; b = x
    while (m != 0) {
        if (m % 2 == 1) r = mul(r, b)
        m = int(m / 2)
        if (m != 0) b = mul(b, b)
    }
    if (neg) { r = (r == 0 || isinf(r)) ? (isinf(r) ? 0 : INF) : 1.0 / r; if (width == "single") r = rs(r) }
    return r
}
# little endian hexadecimal bytes of the double x (never NaN, never a negative zero)
function hexbyte(v) { return sprintf("%02x", v) }
function dbits(x,   s, a, e, m, frac, biased, top, hi, lo, out, i, v) {
    s = 0; a = x; if (a < 0) { s = 1; a = -a }
    if (a == 0) { frac = 0; biased = 0 }
    else if (isinf(a)) { frac = 0; biased = 2047 }
    else {
        e = 0; m = a
        while (m >= 2) { m /= 2; e++ }
        while (m < 1) { m *= 2; e-- }
        if (e < -1022) { frac = a / pow2(-1074); biased = 0 }
        else { frac = (m - 1) * 4503599627370496; biased = e + 1023 }
    }
    hi = int(frac / 4294967296); lo = frac - hi * 4294967296
    top = (s * 2048 + biased) * 1048576 + hi
    out = ""
    for (i = 0; i < 4; i++) { v = lo % 256; out = out hexbyte(v); lo = int(lo / 256) }
    for (i = 0; i < 4; i++) { v = top % 256; out = out hexbyte(v); top = int(top / 256) }
    return out
}
function sbits(x,   s, a, e, m, frac, biased, w, out, i, v) {
    s = 0; a = x; if (a < 0) { s = 1; a = -a }
    if (a == 0) { frac = 0; biased = 0 }
    else if (isinf(a)) { frac = 0; biased = 255 }
    else {
        e = 0; m = a
        while (m >= 2) { m /= 2; e++ }
        while (m < 1) { m *= 2; e-- }
        if (e < -126) { frac = a / pow2(-149); biased = 0 }
        else { frac = (m - 1) * 8388608; biased = e + 127 }
    }
    w = (s * 256 + biased) * 8388608 + frac
    out = ""
    for (i = 0; i < 4; i++) { v = w % 256; out = out hexbyte(v); w = int(w / 256) }
    return out
}
BEGIN {
    INF = 1e308 * 10
    nb = split("1.1 0.9 2.5 -1.5 3.0 0.1 7.0 -0.75", base, " ")
    ne = split("0 1 2 3 5 7 10 13 31 64 100 127 -1 -2 -3 -5 -10 -64 -126 -1022 1000 -1074 1000000 -1000000", ex, " ")
    total = nb * ne
    ty = (width == "single") ? "float32" : "float64"
    size = (width == "single") ? 4 : 8
    if (mode == "src") {
        print "$lang: 6;"
        printf "$buf[%s:%d] out;\n", ty, total
        print "$fn:\"main\"() -> int64 {"
        print "    $var: int64 wide <- 0;"
        print "    $var: int32 narrow <- 0;"
        i = 0
        for (a = 1; a <= nb; a++) for (b = 1; b <= ne; b++) {
            n = ex[b]
            if (i % 3 == 0) printf "    out[%d] <- %s ** %s;\n", i, base[a], (n < 0 ? "(0 - " (-n) ")" : n)
            else if (i % 3 == 1) { printf "    wide <- %d;\n    out[%d] <- %s ** wide;\n", n, i, base[a] }
            else { printf "    narrow <- %d;\n    out[%d] <- %s ** narrow;\n", n, i, base[a] }
            i++
        }
        printf "    $sys_write(1, out, %d);\n", total * size
        print "    $ret 0;"
        print "}"
    } else {
        for (a = 1; a <= nb; a++) for (b = 1; b <= ne; b++) {
            x = base[a] + 0
            if (width == "single") { x = rs(x); printf "%s", sbits(power(x, ex[b] + 0)) }
            else printf "%s", dbits(power(x, ex[b] + 0))
        }
        printf "\n"
    }
}
