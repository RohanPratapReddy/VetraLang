# oracle_salsa.awk : independent gawk models of the ChaCha and Salsa cores used only to generate expectations (never the code under test).
#   gawk -f oracle_salsa.awk -v op=hchacha -v key=HEX64 -v nonce=HEX32            prints the 32 byte HChaCha20 subkey
#   gawk -f oracle_salsa.awk -v op=salsa   -v key=HEX64 -v nonce=HEX16 -v n=LEN   prints n bytes of the Salsa20 stream (counter 0)
#   gawk -f oracle_salsa.awk -v op=hsalsa  -v key=HEX64 -v nonce=HEX32            prints the 32 byte HSalsa20 subkey
function m(x) { return and(x, 4294967295) }
function rotl(x, n) { return m(or(lshift(and(x, 4294967295), n), rshift(and(x, 4294967295), 32 - n))) }
function le(h, i,   s) { s = substr(h, 8 * i + 1, 8); return strtonum("0x" substr(s, 7, 2) substr(s, 5, 2) substr(s, 3, 2) substr(s, 1, 2)) }
function outle(v) { return sprintf("%02x%02x%02x%02x", and(v, 255), and(rshift(v, 8), 255), and(rshift(v, 16), 255), and(rshift(v, 24), 255)) }
function qrc(a, b, c, d) {
    x[a] = m(x[a] + x[b]); x[d] = rotl(xor(x[d], x[a]), 16)
    x[c] = m(x[c] + x[d]); x[b] = rotl(xor(x[b], x[c]), 12)
    x[a] = m(x[a] + x[b]); x[d] = rotl(xor(x[d], x[a]), 8)
    x[c] = m(x[c] + x[d]); x[b] = rotl(xor(x[b], x[c]), 7)
}
function qrs(a, b, c, d) {
    x[b] = xor(x[b], rotl(m(x[a] + x[d]), 7)); x[c] = xor(x[c], rotl(m(x[b] + x[a]), 9))
    x[d] = xor(x[d], rotl(m(x[c] + x[b]), 13)); x[a] = xor(x[a], rotl(m(x[d] + x[c]), 18))
}
function chacha_rounds(   i) { for (i = 0; i < 10; i++) { qrc(0, 4, 8, 12); qrc(1, 5, 9, 13); qrc(2, 6, 10, 14); qrc(3, 7, 11, 15); qrc(0, 5, 10, 15); qrc(1, 6, 11, 12); qrc(2, 7, 8, 13); qrc(3, 4, 9, 14) } }
function salsa_rounds(   i) { for (i = 0; i < 10; i++) { qrs(0, 4, 8, 12); qrs(5, 9, 13, 1); qrs(10, 14, 2, 6); qrs(15, 3, 7, 11); qrs(0, 1, 2, 3); qrs(5, 6, 7, 4); qrs(10, 11, 8, 9); qrs(15, 12, 13, 14) } }
function salsa_state(k, n0, n1, c0, c1,   i) {
    s[0] = 1634760805; s[5] = 857760878; s[10] = 2036477234; s[15] = 1797285236
    for (i = 0; i < 4; i++) { s[1 + i] = le(k, i); s[11 + i] = le(k, 4 + i) }
    s[6] = n0; s[7] = n1; s[8] = c0; s[9] = c1
}
BEGIN {
    if (op == "hchacha") {
        x[0] = 1634760805; x[1] = 857760878; x[2] = 2036477234; x[3] = 1797285236
        for (i = 0; i < 8; i++) x[4 + i] = le(key, i)
        for (i = 0; i < 4; i++) x[12 + i] = le(nonce, i)
        chacha_rounds()
        o = ""; for (i = 0; i < 4; i++) o = o outle(x[i]); for (i = 12; i < 16; i++) o = o outle(x[i]); print o
    } else if (op == "hsalsa") {
        salsa_state(key, le(nonce, 0), le(nonce, 1), le(nonce, 2), le(nonce, 3))
        for (i = 0; i < 16; i++) x[i] = s[i]
        salsa_rounds()
        o = outle(x[0]) outle(x[5]) outle(x[10]) outle(x[15]) outle(x[6]) outle(x[7]) outle(x[8]) outle(x[9]); print o
    } else if (op == "salsa") {
        o = ""
        for (blk = 0; length(o) < 2 * n; blk++) {
            salsa_state(key, le(nonce, 0), le(nonce, 1), blk, 0)
            for (i = 0; i < 16; i++) x[i] = s[i]
            salsa_rounds()
            for (i = 0; i < 16; i++) o = o outle(m(x[i] + s[i]))
        }
        print substr(o, 1, 2 * n)
    }
}
