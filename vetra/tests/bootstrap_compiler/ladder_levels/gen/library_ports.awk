# library_ports.awk : oracle helpers of gen/library_ports.sh (needs u64.awk). Everything here is independent of the compiler.
function ord_init(   i) { if (ORD_OK) return; ORD_OK = 1; for (i = 1; i < 256; i++) ORD[sprintf("%c", i)] = i }
function pat(i) { return (i * 31 + 7) % 256 }
# FNV-1a 64 over n bytes of the pattern, or over the string s when kind is "s"; start is the initial state (hex16)
function fnv64_from(start, kind, s, n, from,   h, i, b) {
    ord_init(); h = start
    for (i = from; i < n; i++) {
        b = (kind == "s") ? ORD[substr(s, i + 1, 1)] : pat(i)
        h = u_mul(u_xor(h, u_from(b)), "00000100000001b3")
    }
    return h
}
function fnv64(kind, s, n) { return fnv64_from("cbf29ce484222325", kind, s, n, 0) }
function fnv32(kind, s, n,   h, i, b) {
    ord_init(); h = "00000000811c9dc5"
    for (i = 0; i < n; i++) {
        b = (kind == "s") ? ORD[substr(s, i + 1, 1)] : pat(i)
        h = u_and(u_mul(u_xor(h, u_from(b)), "0000000001000193"), "00000000ffffffff")
    }
    return h
}
