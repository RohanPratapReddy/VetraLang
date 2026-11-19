# oracle_semver.awk : SemVer 2.0 precedence model; prints the expected "sv" lines of rigor_future_generics (pre releases below, same list order as the unit).
function ci(a, b) { return a < b ? -1 : (a > b ? 1 : 0) }
function isn(s) { return s ~ /^[0-9]+$/ }
function precmp(a, b,   na, nb, x, y, i, n, r) {
    if (a == "" && b == "") return 0
    if (a == "") return 1
    if (b == "") return -1
    na = split(a, x, "."); nb = split(b, y, ".")
    n = na < nb ? na : nb
    for (i = 1; i <= n; i++) {
        if (isn(x[i]) && isn(y[i])) r = ci(x[i] + 0, y[i] + 0)
        else if (isn(x[i])) r = -1
        else if (isn(y[i])) r = 1
        else r = ci(x[i], y[i])
        if (r != 0) return r
    }
    return ci(na, nb)
}
BEGIN {
    np = split("|alpha|alpha.1|alpha.beta|beta|beta.2|beta.11|rc.1|1|2|10|alpha.1.2|alpha.01x|rc.1.0", P, "|")
    for (i = 1; i <= np; i++) for (j = 1; j <= np; j++) printf("sv %s %s %d\n", P[i], P[j], precmp(P[i], P[j]))
    nv = split("1.2.3 1.2.4 1.3.0 2.0.0 1.10.0 1.9.0 0.0.0 1.2.3", V, " ")
    for (i = 1; i <= nv; i++) for (j = 1; j <= nv; j++) {
        split(V[i], a, "."); split(V[j], b, ".")
        r = ci(a[1] + 0, b[1] + 0); if (r == 0) r = ci(a[2] + 0, b[2] + 0); if (r == 0) r = ci(a[3] + 0, b[3] + 0)
        printf("ver %s %s %d\n", V[i], V[j], r)
    }
}
