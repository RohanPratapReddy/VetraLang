# meta_compare.awk : compares two meta dumps (tool dump-meta and oracle meta_dump.awk) line by line. Every field is equal except the values of the numeric fallback rows
# (lines "num"): the probe index is equal, the central difference (micro units) differs by at most 1 + 1e-6 |v| and the error bound (pico units) by at most 8 + 1e-3 |b|.
# Usage: awk -f meta_compare.awk TOOL_DUMP ORACLE_DUMP     prints "diff LINE" for each difference and "compared N lines"; exit status 1 when any line differs.
function absv(x) { return x < 0 ? -x : x }
function near(a, b, base, rel) { if (a == "big" || b == "big") return a == b; return absv(a - b) <= base + rel * absv(b) }
FNR == NR { l[FNR] = $0; n = FNR; next }
{
    m++
    if (!(m in l)) { print "diff extra oracle line " m; bad++; next }
    if (l[m] == $0) next
    split(l[m], a, "\t"); split($0, b, "\t")
    if (a[1] == "num" && b[1] == "num" && a[2] == b[2] && a[3] == b[3] && near(a[4], b[4], 1, 0.000001) && near(a[5], b[5], 8, 0.001)) next
    print "diff line " m ": " l[m] " <> " $0; bad++
}
END { if (m != n) { print "diff line counts " n " " m; bad++ } print "compared " m " lines"; exit(bad > 0) }
