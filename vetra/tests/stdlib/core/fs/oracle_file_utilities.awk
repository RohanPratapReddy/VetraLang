# oracle_file_utilities.awk : stat.filemode model (all file types, permission, setuid, setgid, sticky bits) and linecache line splitting over pseudo random texts.
function nx() { seed = (seed * 16807) % 2147483647; return seed }
function bit(m, b) { return int(m / b) % 2 }
function fmode(m,   ft, t, s, i, r, x, b) {
    ft = int(m / 4096) * 4096
    t = (ft == 16384) ? "d" : (ft == 8192) ? "c" : (ft == 24576) ? "b" : (ft == 32768) ? "-" : (ft == 4096) ? "p" : (ft == 40960) ? "l" : (ft == 49152) ? "s" : "?"
    r = t
    for (i = 0; i < 3; i++) {
        b = 2 ^ (8 - 3 * i)
        r = r (bit(m, b) ? "r" : "-") (bit(m, b / 2) ? "w" : "-")
        x = bit(m, b / 4)
        if (i == 0) r = r (bit(m, 2048) ? (x ? "s" : "S") : (x ? "x" : "-"))
        else if (i == 1) r = r (bit(m, 1024) ? (x ? "s" : "S") : (x ? "x" : "-"))
        else r = r (bit(m, 512) ? (x ? "t" : "T") : (x ? "x" : "-"))
    }
    return r
}
function show(s) { gsub(/\n/, "~N", s); return s }
BEGIN {
    seed = 2718
    ts[0] = 16384; ts[1] = 8192; ts[2] = 24576; ts[3] = 32768; ts[4] = 4096; ts[5] = 40960; ts[6] = 49152; ts[7] = 0
    for (t = 0; t < 300; t++) {
        m = ts[nx() % 8] + nx() % 4096
        printf("mode %d %s\n", m, fmode(m))
    }
    for (t = 0; t < 60; t++) {
        n = nx() % 8; txt = ""
        for (i = 0; i < n; i++) { k = nx() % 4; txt = txt (k == 0 ? "\n" : (k == 1 ? "ab" : (k == 2 ? "c" : "\n\n"))) }
        printf("text %s\n", show(txt))
        nl = split(txt, L, "\n"); cnt = 0
        # lines are separated by newline; a final piece without newline counts, an empty tail does not
        for (i = 1; i <= nl; i++) { if (i < nl) { Lx[++cnt] = L[i] "\n" } else if (L[i] != "") { Lx[++cnt] = L[i] } }
        printf("count %d\n", cnt)
        for (i = 1; i <= cnt + 1; i++) printf("line %d %s\n", i, i <= cnt ? show(Lx[i]) : "E")
    }
}
