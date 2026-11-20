# gen_record.awk : independent oracle for the 32 byte directory record of docs/platform/vvm/31 section 10 (extent 5, tile 1, device 2, tier 1, state 2, version 8, owner 3, flags 4) with a bitwise CRC32C over the first 28 bytes.
function xor32(a, b,   r, i, p) { r = 0; p = 1; for (i = 0; i < 32; i++) { if ((a % 2) != (b % 2)) r += p; a = int(a / 2); b = int(b / 2); p *= 2 } return r }
function put(v, n,   i) { for (i = 0; i < n; i++) { out[len++] = v % 256; v = int(v / 256) } }
BEGIN {
    put(5, 8); put(1, 4); put(2, 2); put(1, 1); put(2, 1); put(8, 4); put(3, 4); put(4, 4)
    c = 4294967295
    for (i = 0; i < 28; i++) { c = xor32(c, out[i]); for (j = 0; j < 8; j++) { if (c % 2 == 1) c = xor32(int(c / 2), 2197175160); else c = int(c / 2) } }
    c = xor32(c, 4294967295)
    put(c, 4)
    s = ""; for (i = 0; i < 32; i++) s = s sprintf("%02x", out[i]); print s
}
