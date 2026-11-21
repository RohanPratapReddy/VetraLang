# extract_forms.awk : reads derivatives-unified.csv (44 columns, quoted cells) and writes the hex cells of columns 43 and 44 as tab separated lines for the index builder.
#   R <pid> <domain> <kind> <pattern_kind> <method> <derivative hex or -> <form count>      one line per row that has at least one converted hex cell
#   F <pid> <form index> <hex>                                                                one line per converted form (column 43), index from zero
# method is the first letter of the tag of column 42: e exact, a approx, l lookup, n numeric. Rows without any hex cell write nothing; prose rows (column 41 holds the catalog-bound form pat_p<hex>) write nothing either: they are identified by their pattern columns, never by hash.
function cell(   m, c) {
    if (substr(rest, 1, 1) == "\"") {
        m = match(rest, /^"([^"]|"")*"(,|$)/)
        c = substr(rest, 2, RLENGTH - 2 - (substr(rest, RLENGTH, 1) == "," ? 1 : 0))
        gsub(/""/, "\"", c)
    } else {
        m = match(rest, /^[^,]*(,|$)/)
        c = substr(rest, 1, RLENGTH - (substr(rest, RLENGTH, 1) == "," ? 1 : 0))
    }
    rest = substr(rest, RLENGTH + 1)
    return c
}
NR == 1 { next }
{
    rest = $0
    for (i = 1; i <= 44; i++) col[i] = cell()
    if (i != 45) { print "extract_forms: bad row " NR > "/dev/stderr"; bad++; next }
    if (col[1] ~ /^@/) next   # domain and regex set rows carry no forms
    # prose rows (catalog-bound form pat_p<hex>) are identified by their pattern columns, never by hash
    if (col[41] ~ /pat_p[0-9a-f]+/) { prose++; next }
    hl = col[43]; sub(/^\[/, "", hl); sub(/\]$/, "", hl)
    n = split(hl, hv, ", ")
    cnt = 0
    for (k = 1; k <= n; k++) if (hv[k] != "none" && hv[k] != "") cnt++
    dh = col[44]
    if (cnt == 0 && (dh == "none" || dh == "")) next
    m = substr(col[42], 2, 1)
    if (dh == "none" || dh == "") dh = "-"
    printf "R\t%s\t%s\t%s\t%s\t%s\t%s\t%d\n", col[2], col[7], col[15], col[26], m, dh, cnt
    for (k = 1; k <= n; k++) if (hv[k] != "none" && hv[k] != "") printf "F\t%s\t%d\t%s\n", col[2], k - 1, hv[k]
}
END { printf "extract_forms: %d prose rows skipped\n", prose > "/dev/stderr"; if (bad) exit 1 }
