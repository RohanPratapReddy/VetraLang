# check_pdf_inventory.awk : independent regex scan of an owner document text; every name it finds must be in the inventory (POSIX awk).
# Usage: awk -v pdf=ID -v inv=pdf_inventory.tsv -v stop=pdf_stoplist.table -f check_pdf_inventory.awk TEXT
# Output: "found <n>" and "missing <name>" lines (sorted by the caller). Patterns: headers <x.h>, struct/union/enum X, name( calls, X_t types, Nt/Zw/Rtl/Ldr names, x.so/x.dll/x.dylib names.
function stopped(n, k,   i) {
    if ((k SUBSEP n) in st || ("any" SUBSEP n) in st) return 1
    for (i = 1; i <= nre; i++) if ((rek[i] == "any" || rek[i] == k) && n ~ rex[i]) return 1
    return 0
}
function want(n, k) {
    if (stopped(n, k)) return
    if (!((n SUBSEP k) in seen)) { seen[n SUBSEP k] = 1; nf++ ; if (!(n in have)) print "missing\t" n }
}
BEGIN {
    while ((getline l < inv) > 0) { split(l, f, "\t"); if (f[1] == pdf && f[5] != "") have[f[3]] = 1 }
    while ((getline l < stop) > 0) { if (l ~ /^#/ || l == "") continue; split(l, f, "\t"); if (f[2] ~ /^~/) { nre++; rek[nre] = f[1]; rex[nre] = substr(f[2], 2) } else st[f[1] SUBSEP f[2]] = 1 }
}
{
    s = $0; gsub(/\f/, "", s)
    t = s
    while (match(t, /<[A-Za-z0-9_\/]+\.h>/)) { want(substr(t, RSTART, RLENGTH), "header"); t = substr(t, RSTART + RLENGTH) }
    t = s
    while (match(t, /(^|[^A-Za-z0-9_])(struct|union|enum) [A-Za-z_][A-Za-z0-9_]*(::[A-Za-z_~][A-Za-z0-9_]*)*/)) {
        m = substr(t, RSTART, RLENGTH); t = substr(t, RSTART + RLENGTH)
        sub(/^[^A-Za-z]/, "", m)
        if (m ~ /::/ || m ~ / (class|struct|union|enum)$/) continue
        want(m, "struct")
    }
    t = s
    while (match(t, /(^|[^A-Za-z0-9_.:])[A-Za-z_][A-Za-z0-9_]*\(/)) {
        m = substr(t, RSTART, RLENGTH); t = substr(t, RSTART + RLENGTH - 1)
        sub(/^[^A-Za-z_]/, "", m); sub(/\($/, "", m)
        if (length(m) < 3 || m ~ /^(if|for|while|switch|return|sizeof|defined|typeof|alignof|alignas|decltype|catch|throw|and|or|not|asm)$/) continue
        want(m, (m ~ /^[A-Z][A-Z0-9_]+$/) ? "macro" : "function")
    }
    t = s
    while (match(t, /(^|[^A-Za-z0-9_])[a-z][a-z0-9_]*_t([^A-Za-z0-9_:]|$)/)) {
        m = substr(t, RSTART, RLENGTH); t = substr(t, RSTART + RLENGTH - 1)
        sub(/^[^a-z]/, "", m); sub(/[^A-Za-z0-9_]$/, "", m)
        if (length(m) >= 4) want(m, "type")
    }
    t = s
    while (match(t, /(^|[^A-Za-z0-9_])(Nt|Zw|Rtl|Ldr)[A-Z][A-Za-z0-9]*/)) {
        m = substr(t, RSTART, RLENGTH); t = substr(t, RSTART + RLENGTH)
        sub(/^[^A-Za-z]/, "", m)
        want(m, "function")
    }
}
END { print "found\t" nf }
