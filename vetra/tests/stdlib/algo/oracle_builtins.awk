# oracle_builtins.awk : independent model of builtins_bin/oct/hex, chr/ord (UTF-8 by hand), floor divmod, modular pow and banker rounding.
function nx() { seed = (seed * 16807) % 2147483647; return seed }
function rad(x, b, pre,   neg, s, d) {
    neg = x < 0; if (neg) x = -x
    s = ""; if (x == 0) s = "0"
    while (x > 0) { d = x % b; s = substr("0123456789abcdef", d + 1, 1) s; x = (x - d) / b }
    return (neg ? "-" : "") "0" pre s
}
function fl(a, b,   q) { q = int(a / b); if ((a - q * b != 0) && ((a < 0) != (b < 0))) q--; return q }
function hx(v) { return sprintf("%02x", v) }
function utf8(cp) {
    if (cp < 128) return hx(cp)
    if (cp < 2048) return hx(192 + int(cp / 64)) hx(128 + cp % 64)
    if (cp < 65536) return hx(224 + int(cp / 4096)) hx(128 + int(cp / 64) % 64) hx(128 + cp % 64)
    return hx(240 + int(cp / 262144)) hx(128 + int(cp / 4096) % 64) hx(128 + int(cp / 64) % 64) hx(128 + cp % 64)
}
function rne(x, u,   q, f, r) { q = x / u; f = int(q); if (q < 0 && q != f) f--; r = q - f; if (r > 0.5) f++; else if (r == 0.5 && f % 2 != 0) f++; return f * u }
function pw(b, e, m,   r) { r = 1; b = b % m; if (b < 0) b += m; while (e > 0) { if (e % 2 == 1) r = (r * b) % m; b = (b * b) % m; e = int(e / 2) } return r % m }
BEGIN {
    seed = 31337
    for (t = 0; t < 120; t++) {
        sh = nx() % 40; x = (nx() % 2000001 - 1000000) * (2 ^ (sh % 20)); if (t % 7 == 0) x = 0
        printf("radix %d %s %s %s\n", x, rad(x, 2, "b"), rad(x, 8, "o"), rad(x, 16, "x"))
    }
    cps[1] = 0; cps[2] = 127; cps[3] = 128; cps[4] = 2047; cps[5] = 2048; cps[6] = 55295; cps[7] = 57344; cps[8] = 65535; cps[9] = 65536; cps[10] = 1114111
    for (i = 1; i <= 10; i++) printf("chr %d %s\n", cps[i], utf8(cps[i]))
    for (t = 0; t < 60; t++) {
        cp = nx() % 1114112; if (cp >= 55296 && cp <= 57343) cp -= 2048
        printf("chr %d %s\n", cp, utf8(cp))
    }
    for (t = 0; t < 150; t++) {
        a = nx() % 2000001 - 1000000; b = nx() % 2001 - 1000; if (b == 0) { printf("divmod %d 0 E\n", a); continue }
        q = fl(a, b); printf("divmod %d %d %d %d\n", a, b, q, a - q * b)
    }
    for (t = 0; t < 80; t++) {
        b = nx() % 2001 - 1000; e = nx() % 60; m = nx() % 999999 + 2
        printf("powmod %d %d %d %d\n", b, e, m, pw(b, e, m))
    }
    for (t = 0; t < 120; t++) {
        x = nx() % 20001 - 10000; u = nx() % 9 + 1
        printf("round %d %d %d\n", x, u, rne(x, u))
    }
}
