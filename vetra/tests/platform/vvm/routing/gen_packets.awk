# gen_packets.awk : independent oracle for the byte layouts of docs/platform/vvm/33 section 3 and 4: prints the hex of the six packets of packet_vectors.vtra, with a bitwise CRC32C (polynomial 0x82F63B78 reflected) computed here.
# Usage: awk -f gen_packets.awk > packet_vectors.expect.part
function b(v, n,   i) { for (i = 0; i < n; i++) { out[len++] = v % 256; v = int(v / 256) } }
function put(off, v, n,   i) { for (i = 0; i < n; i++) { out[off + i] = v % 256; v = int(v / 256) } }
function crc32c(n,   i, j, c, byte) {
    c = 4294967295
    for (i = 0; i < n; i++) {
        byte = out[i]
        c = xor32(c, byte)
        for (j = 0; j < 8; j++) { if (c % 2 == 1) c = xor32(int(c / 2), 2197175160); else c = int(c / 2) }
    }
    return xor32(c, 4294967295)
}
function xor32(a, bb,   r, i, p) { r = 0; p = 1; for (i = 0; i < 32; i++) { if ((a % 2) != (bb % 2)) r += p; a = int(a / 2); bb = int(bb / 2); p *= 2 } return r }
function begin(op, flags, work, parent, queue, dev, lane, ndeps, epoch, cap, deadline) {
    len = 0; delete out
    b(22083, 2); b(op, 1); b(flags, 1); b(0, 4); b(work, 8); b(parent, 8); b(queue, 2); b(dev, 2); b(lane, 1); b(ndeps, 1); b(epoch, 2); b(cap, 8); b(deadline, 4); b(0, 4)
}
function finish(   n, i, c, s) {
    n = int((len + 63) / 64) * 64
    while (len < n) out[len++] = 0
    put(4, n, 4)
    put(44, 0, 4)
    c = crc32c(n)
    put(44, c, 4)
    s = ""
    for (i = 0; i < n; i++) s = s sprintf("%02x", out[i])
    print s
}
BEGIN {
    # LAUNCH w=101 with one dependency
    begin(2, 1, 101, 0, 5, 1, 2, 1, 4660, 694488913125, 5000)
    b(77, 8)
    b(73588229205, 8); b(9, 4); b(16, 4); b(64, 4); b(1, 4); b(32, 4); b(32, 4); b(1, 4); b(49152, 4); b(2, 2); b(0, 6)
    b(3, 8); b(7, 4); b(0, 1); b(0, 3); b(4, 8); b(8, 4); b(1, 1); b(0, 3)
    finish()
    # COPY w=102 signal
    begin(3, 2, 102, 0, 7, 2, 0, 0, 4660, 694488913125, 0)
    b(5, 8); b(1, 4); b(65535, 2); b(0, 2); b(5, 8); b(1, 4); b(2, 2); b(0, 2); b(67108864, 8); b(0, 1); b(0, 7)
    finish()
    # MAP w=103
    begin(8, 0, 103, 0, 7, 1, 0, 0, 4660, 694488913125, 0)
    b(9, 8); b(4194304, 8); b(1, 2); b(1, 1); b(1, 1); b(3, 1); b(0, 3)
    finish()
    # FENCE w=104 waits 203 206
    begin(4, 0, 104, 0, 0, 0, 0, 0, 4660, 694488913125, 0)
    b(2, 8); b(2, 4); b(0, 4); b(203, 8); b(206, 8)
    finish()
    # completion of LAUNCH (0x82) w=101: status 9909
    begin(130, 0, 101, 0, 5, 1, 2, 0, 4660, 694488913125, 0)
    b(9909, 2); b(0, 6); b(1000, 8); b(2500, 8); b(4096, 8); b(77, 8); b(1, 4); b(2, 4); b(3, 4); b(4, 4)
    finish()
    # CANCEL w=105 target 101 subtree
    begin(7, 16, 105, 101, 0, 0, 1, 0, 4660, 694488913125, 0)
    b(101, 8); b(1, 1); b(0, 7)
    finish()
}
