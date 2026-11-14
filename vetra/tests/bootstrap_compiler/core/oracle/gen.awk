# gen.awk : writes the batch inputs (<dir>/<name>.in) and the expected outputs (<dir>/<name>.want) of the core test layer.
# Usage: awk -f oracle.awk -f gen.awk -v dir=<existing directory>
# Every expected line is computed with oracle.awk (string arithmetic, byte tables), never with the code under test.

function put(name, in_line, want_line) {
    print in_line > (dir "/" name ".in")
    print want_line > (dir "/" name ".want")
    count[name]++
}
function ch(b) { return sprintf("%c", b) }
function rnd() { seed = (seed * 75 + 74) % 65537; return seed }
function rhex(   i, s) { s = ""; for (i = 0; i < 4; i++) s = s sprintf("%04x", rnd() % 65536); return s }
function rhexlen(n,   s) { s = rhex() rhex(); return substr(s, 1, n) }

BEGIN {
    seed = 12345
    base = "abcdefghijklmnopqrstuvwxyz0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"
    # ---- len
    for (n = 0; n <= 40; n++) put("len", substr(base, 1, n), n)
    put("len", "with space", 10); put("len", "tab\tinside", 10); put("len", "quote\"and'apostrophe", 20)
    for (b = 1; b < 256; b++) if (b != 10) put("len", ch(b), 1)
    for (b = 1; b < 256; b += 5) if (b != 10) put("len", ch(b) ch(b), 2)
    # ---- cmp: all ordered pairs of a fixed set
    ns = split("|a|b|ab|abc|abd|ab\001|\200|\377|a\200|A|Z|aa|a b|abcdefgh|abcdefghi|abcdefgi|abcdefgh\001", sset, "|")
    for (i = 1; i <= ns; i++) for (j = 1; j <= ns; j++) {
        c = bytecmp(sset[i], sset[j])
        put("cmp", sset[i] "\t" sset[j], c " " c " " (c == 0 ? 1 : 0) " " (c == 0 ? 1 : 0))
    }
    # ---- find, starts, ends over hay x needle
    nh = split("|a|abc|hello world|aaaa|abababab|xyz\200abc|abcabcabc", hay, "|")
    nn = split("|a|b|abc|ab|ba|world|o w|aaaa|aaaaa|\200a|zzz|abababab|bc|cab|c", nee, "|")
    for (i = 1; i <= nh; i++) for (j = 1; j <= nn; j++) {
        h = hay[i]; nd = nee[j]
        idx = (nd == "") ? 0 : index(h, nd) - 1
        put("find", h "\t" nd, idx)
        put("starts", h "\t" nd, (length(nd) <= length(h) && substr(h, 1, length(nd)) == nd) ? 1 : 0)
        put("ends", h "\t" nd, (length(nd) <= length(h) && substr(h, length(h) - length(nd) + 1) == nd) ? 1 : 0)
    }
    # ---- u64 parse
    zero = "0000000000000000"
    nu = split("0|1|9|10|00000|0007|18446744073709551615|18446744073709551614|18446744073709551616|18446744073709551620|99999999999999999999|184467440737095516150|00000000000000000000018446744073709551615|000000000000000000000000000000000000000000000000000001|1844674407370955161a|99999999999999999999x|1844674407370955162x|a1|1 | 1|1_0|0x10|-1|+1|1.5|1e3|9223372036854775807|9223372036854775808|9223372036854775809|4294967295|4294967296|12345678901234567890|", u, "|")
    for (i = 1; i <= nu; i++) {
        s = u[i]
        if (s !~ /^[0-9]+$/) { put("u64", s, "1 " zero); continue }
        t = s; sub(/^0+/, "", t); if (t == "") t = "0"
        if (dcmp(t, "18446744073709551615") > 0) put("u64", s, "2 " zero)
        else put("u64", s, "0 " pad16(dec2hex(t)))
    }
    for (k = 0; k <= 19; k++) {
        p = "1"; for (m = 0; m < k; m++) p = p "0"
        q = ""; for (m = 0; m < k; m++) q = q "9"
        for (w = 0; w < 2; w++) {
            s = (w == 0) ? p : q
            if (s == "") continue
            if (dcmp(s, "18446744073709551615") > 0) put("u64", s, "2 " zero); else put("u64", s, "0 " pad16(dec2hex(s)))
        }
    }
    for (i = 0; i < 24; i++) { hx = rhex(); put("u64", hex2dec(hx), "0 " hx) }
    # ---- i64 parse
    ni = split("0|-0|1|-1|9223372036854775807|9223372036854775808|-9223372036854775808|-9223372036854775809|-|--1|-+1|+5| -1|-1 |-a|1-|18446744073709551615|-18446744073709551615|18446744073709551616|-18446744073709551616|-00000000009223372036854775808|-00000000009223372036854775809|0000009223372036854775807|-99999999999999999999|99999999999999999999|-1x|9223372036854775807x|-9223372036854775808x|123|-123|-4294967296|4294967296|", iv, "|")
    for (i = 1; i <= ni; i++) {
        s = iv[i]; neg = 0; t = s
        if (substr(t, 1, 1) == "-") { neg = 1; t = substr(t, 2) }
        if (t !~ /^[0-9]+$/) { put("i64", s, "1 " zero); continue }
        sub(/^0+/, "", t); if (t == "") t = "0"
        if (dcmp(t, "18446744073709551615") > 0) { put("i64", s, "2 " zero); continue }
        lim = neg ? "9223372036854775808" : "9223372036854775807"
        if (dcmp(t, lim) > 0) { put("i64", s, "2 " zero); continue }
        hx = pad16(dec2hex(t)); if (neg) hx = neg64(hx)
        put("i64", s, "0 " hx)
    }
    for (i = 0; i < 20; i++) {
        hx = rhex(); top = hexv(substr(hx, 1, 1))
        put("i64", signed_dec(hx), "0 " hx)
    }
    # ---- hex parse
    nx = split("0|f|F|ff|fF|FF|0000000000000000ff|ffffffffffffffff|FFFFFFFFFFFFFFFF|10000000000000000|fffffffffffffffff|00000000000000000000000000000001|0000000000000000ffffffffffffffff|0000000000000000fffffffffffffffff|g|0x1|1 |ffffffffffffffffg|10000000000000000g|-1|+1|8000000000000000|7fffffffffffffff|DeadBeef|deadbeefdeadbeef|123456789abcdef0|", xv, "|")
    for (i = 1; i <= nx; i++) {
        s = xv[i]
        if (s !~ /^[0-9a-fA-F]+$/) { put("hex", s, "1 " zero); continue }
        t = tolower(s); sub(/^0+/, "", t)
        if (length(t) > 16) put("hex", s, "2 " zero); else put("hex", s, "0 " pad16(t))
    }
    for (i = 1; i <= 16; i++) { hx = rhexlen(i); put("hex", hx, "0 " pad16(tolower(hx))); put("hex", toupper(hx), "0 " pad16(tolower(hx))) }
    # ---- fmt_u64 / fmt_i64 over the same values
    nf = split("0000000000000000|0000000000000001|0000000000000009|000000000000000a|0000000000000063|0000000000000064|00000000000003e7|00000000000003e8|000000000000270f|0000000000002710|00000000000f423f|00000000000f4240|000000003b9ac9ff|000000003b9aca00|00000000ffffffff|0000000100000000|002386f26fc0ffff|002386f26fc10000|0de0b6b3a763ffff|0de0b6b3a7640000|7fffffffffffffff|8000000000000000|8000000000000001|ffffffffffffffff|fffffffffffffffe|ffffffff00000000|ffffffff7fffffff|fffffffffffffc18|ff00ff00ff00ff00|0123456789abcdef", fv, "|")
    for (i = 1; i <= nf; i++) { put("fmt_u64", fv[i], hex2dec(fv[i])); put("fmt_i64", fv[i], signed_dec(fv[i])) }
    for (i = 0; i < 20; i++) { hx = rhex(); put("fmt_u64", hx, hex2dec(hx)); put("fmt_i64", hx, signed_dec(hx)) }
    # ---- fmt_hex with minimum digit counts
    nv = split("0000000000000000|0000000000000001|000000000000000f|0000000000000010|00000000000000ff|0000000000000100|deadbeef00000000|ffffffffffffffff|8000000000000000", hv, "|")
    for (i = 1; i <= nv; i++) for (m = -1; m <= 17; m += 3) {
        t = strip0(hv[i]); mm = m; if (mm < 1) mm = 1; if (mm > 16) mm = 16
        while (length(t) < mm) t = "0" t
        put("fmt_hex", hv[i] "\t" m, t " " length(t))
    }
    # ---- hashing: fnv, stream, cstr over single bytes and texts
    put("fnv", "", fnv("")); put("fnv", "a", fnv("a")); put("fnv", "foobar", fnv("foobar"))
    for (n = 1; n <= 40; n++) put("fnv", substr(base, 1, n), fnv(substr(base, 1, n)))
    for (b = 1; b < 256; b++) if (b != 10) put("fnv", ch(b), fnv(ch(b)))
    for (n = 0; n <= 40; n++) { h = fnv(substr(base, 1, n)); put("stream", substr(base, 1, n), h " " h " " h) }
    for (n = 1; n <= 30; n++) put("cstr", substr(base, n, 20), fnv(substr(base, n, 20)))
    gold = "9e3779b97f4a7c15"
    for (i = 0; i < 30; i++) {
        hh = rhex(); sc = (i < 4) ? sprintf("%016x", i) : rhex()
        if (i == 4) sc = "ffffffffffffffff"
        put("mix", hh "\t" sc, xor64(hh, mul64(sc, gold)))
    }
    nc = split("1|2|16|1024|65536|1048576|2147483648|4294967296", cp, "|")
    for (i = 0; i < 24; i++) {
        hh = rhex(); c = cp[(i % nc) + 1]
        folded = xor64(hh, "00000000" substr(hh, 1, 8))
        low = hex2dec(substr(folded, 9, 8))
        idx = low % c
        put("index", hh "\t" c, idx " " ((idx + 1) % c) " " ((idx + 2) % c))
    }
    for (name in count) close(dir "/" name ".in")
    for (name in count) close(dir "/" name ".want")
}
