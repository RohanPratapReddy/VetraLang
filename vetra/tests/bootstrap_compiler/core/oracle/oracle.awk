# oracle.awk : independent models for the core test layer (POSIX awk, runs under mawk and gawk, LC_ALL=C).
# 64-bit values are 16-digit lowercase hexadecimal strings; every function works on strings and on numbers below 2^53 only, so the
# models share no code and no arithmetic with the Vetra parts they check.

function hexv(c) { return index("0123456789abcdef", tolower(c)) - 1 }
function pad16(h) { while (length(h) < 16) h = "0" h; return h }
function strip0(h) { sub(/^0+/, "", h); return (h == "") ? "0" : h }
function limb(h, k) {
    h = pad16(h)
    return hexv(substr(h, 17 - 4 * k, 1)) * 4096 + hexv(substr(h, 18 - 4 * k, 1)) * 256 + hexv(substr(h, 19 - 4 * k, 1)) * 16 + hexv(substr(h, 20 - 4 * k, 1))
}
function mul64(a, b,   i, j, k, acc, la, lb) {
    for (i = 1; i <= 4; i++) { la[i] = limb(a, i); lb[i] = limb(b, i) }
    for (k = 1; k <= 5; k++) acc[k] = 0
    for (i = 1; i <= 4; i++) for (j = 1; j <= 4; j++) if (i + j - 1 <= 4) acc[i + j - 1] += la[i] * lb[j]
    for (k = 1; k < 4; k++) { acc[k + 1] += int(acc[k] / 65536); acc[k] = acc[k] % 65536 }
    acc[4] = acc[4] % 65536
    return sprintf("%04x%04x%04x%04x", acc[4], acc[3], acc[2], acc[1])
}
function xorn(x, y,   b, r) {
    r = 0
    for (b = 1; b <= 8; b *= 2) if ((int(x / b) % 2) != (int(y / b) % 2)) r += b
    return r
}
function xor64(a, b,   i, r) {
    a = pad16(a); b = pad16(b); r = ""
    for (i = 1; i <= 16; i++) r = r substr("0123456789abcdef", xorn(hexv(substr(a, i, 1)), hexv(substr(b, i, 1))) + 1, 1)
    return r
}
function neg64(h,   i, d, c, r, x) {
    h = pad16(h); c = 1; r = ""
    for (i = 16; i >= 1; i--) {
        d = 15 - hexv(substr(h, i, 1)) + c
        c = 0
        if (d > 15) { d -= 16; c = 1 }
        r = substr("0123456789abcdef", d + 1, 1) r
    }
    return r
}
function muladd(s, m, a,   i, c, x, out) {
    c = a; out = ""
    for (i = length(s); i >= 1; i--) { x = substr(s, i, 1) * m + c; out = (x % 10) out; c = int(x / 10) }
    while (c > 0) { out = (c % 10) out; c = int(c / 10) }
    sub(/^0+/, "", out)
    return (out == "") ? "0" : out
}
function hex2dec(h,   i, d) {
    d = "0"; h = tolower(h)
    for (i = 1; i <= length(h); i++) d = muladd(d, 16, hexv(substr(h, i, 1)))
    return d
}
function dec2hex(d,   out, q, i, r, x) {
    out = ""
    while (d != "0" && d != "") {
        q = ""; r = 0
        for (i = 1; i <= length(d); i++) { x = r * 10 + substr(d, i, 1); q = q int(x / 16); r = x % 16 }
        out = substr("0123456789abcdef", r + 1, 1) out
        sub(/^0+/, "", q); d = (q == "") ? "0" : q
    }
    return (out == "") ? "0" : out
}
# dcmp(a, b): compares two non-negative decimal strings without leading zeros: -1, 0, 1
function dcmp(a, b) {
    if (length(a) != length(b)) return (length(a) < length(b)) ? -1 : 1
    a = a ""; b = b ""
    return (a < b) ? -1 : ((a > b) ? 1 : 0)
}
function signed_dec(h,   top) {
    top = hexv(substr(pad16(h), 1, 1))
    if (top >= 8) return "-" hex2dec(neg64(h))
    return hex2dec(h)
}
function init_ord(   i) { for (i = 1; i < 256; i++) ord[sprintf("%c", i)] = i }
function fnv(s,   h, i) {
    if (!ordinit) { init_ord(); ordinit = 1 }
    h = "cbf29ce484222325"
    for (i = 1; i <= length(s); i++) h = mul64(xor64(h, sprintf("%016x", ord[substr(s, i, 1)])), "00000100000001b3")
    return h
}
# bytecmp(a, b): -1, 0, 1 comparing as unsigned bytes, a proper prefix first
function bytecmp(a, b,   i, n, x, y) {
    if (!ordinit) { init_ord(); ordinit = 1 }
    n = length(a) < length(b) ? length(a) : length(b)
    for (i = 1; i <= n; i++) {
        x = ord[substr(a, i, 1)]; y = ord[substr(b, i, 1)]
        if (x != y) return (x < y) ? -1 : 1
    }
    if (length(a) != length(b)) return (length(a) < length(b)) ? -1 : 1
    return 0
}
