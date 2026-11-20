# oracle.awk : independent computation of the row bytes of err.vrg from seed text (docs/platform/vre/10-error-registry-vrg-format.md, section on the row).
# Input: the seed text. Output: one line per R row, the 64 row bytes as 128 lowercase hex digits. Portable awk arithmetic only (values stay below 2^53).
# The pool layout follows the writer: a zero byte, then the module paths and band labels (text and a zero byte, nothing for an empty text), then the
# names in the six bit alphabet (symbols MSB first, a zero symbol ends the name, padded with zero bits to a byte).
BEGIN { FS = "\t"; pool = 1; hexd = "0123456789abcdef" }
function put(off, n, v,   i) { for (i = n - 1; i >= 0; i--) { b[off + i] = v % 256; v = int(v / 256) } }
function sym(c,   p) {
    if (c == "_") return 1
    p = index("abcdefghijklmnopqrstuvwxyz", c); if (p) return p + 1
    p = index("ABCDEFGHIJKLMNOPQRSTUVWXYZ", c); if (p) return p + 27
    p = index("0123456789", c); if (p) return p + 53
    return 0
}
function hex2(v) { return substr(hexd, int(v / 16) + 1, 1) substr(hexd, v % 16 + 1, 1) }
$1 == "M" { if (length($3)) pool += length($3) + 1; next }
$1 == "N" { if (length($6)) pool += length($6) + 1; next }
$1 == "R" {
    nref = pool; nb = int(((length($4) + 1) * 6 + 7) / 8); pool += nb
    for (i = 0; i < 64; i++) b[i] = 0
    put(0, 2, $14 * 4096 + $15 * 16 + $16)
    put(2, 2, $7 * 8192 + $8 * 1024 + $9 * 256 + $10 * 64 + $6 * 16 + $11)
    put(4, 4, $5 * 65536 + $12 * 256 + $13 * 4)
    put(8, 4, $2); put(12, 4, $3)
    put(28, 4, $17 * 65536)
    put(32, 3, nref)
    put(60, 2, 1)
    sum = 0
    for (i = 0; i < 64; i += 2) if (i != 46) sum += b[i] * 256 + b[i + 1]
    put(46, 2, (65535 - sum % 65536) % 65536)
    line = ""
    for (i = 0; i < 64; i++) line = line hex2(b[i])
    print line
}
