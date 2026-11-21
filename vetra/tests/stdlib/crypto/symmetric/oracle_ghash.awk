# oracle_ghash.awk : independent gawk model of GHASH (SP 800-38D 6.3), bit by bit on byte arrays. Used only to generate expectations.
#   gawk -f oracle_ghash.awk -v h=HEX32 -v data=HEX     data is a whole number of 16 byte blocks; prints the 16 byte GHASH
function mul(   i, j, bit, lsb, zb, vb, c) {
    for (i = 0; i < 16; i++) { z[i] = 0; v[i] = hh[i] }
    for (i = 0; i < 128; i++) {
        bit = and(rshift(y[int(i / 8)], 7 - (i % 8)), 1)
        if (bit) for (j = 0; j < 16; j++) z[j] = xor(z[j], v[j])
        lsb = and(v[15], 1)
        for (j = 15; j >= 0; j--) { c = (j > 0) ? and(v[j - 1], 1) : 0; v[j] = or(rshift(v[j], 1), lshift(c, 7)) }
        if (lsb) v[0] = xor(v[0], 225)
    }
    for (i = 0; i < 16; i++) y[i] = z[i]
}
BEGIN {
    for (i = 0; i < 16; i++) { hh[i] = strtonum("0x" substr(h, 2 * i + 1, 2)); y[i] = 0 }
    for (b = 0; b < length(data) / 32; b++) {
        for (i = 0; i < 16; i++) y[i] = xor(y[i], strtonum("0x" substr(data, 32 * b + 2 * i + 1, 2)))
        mul()
    }
    s = ""; for (i = 0; i < 16; i++) s = s sprintf("%02x", y[i]); print s
}
