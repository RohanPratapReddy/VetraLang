# feature_classify.awk : which language or runtime feature gates a ledger row (POSIX awk). Input: the ledger files (the file name tells the scope: *_libraries.tsv = libraries, topics.tsv = topics, else std).
# Rows: status blocked or stub, or subset with a recorded reason (vwhy) = class doc; status unmapped = class proj (projection from the signature, kind and area). Rules: feature_rules.table.
# Output (tab separated): id, language, scope, unit, area, status, class, feature, owner
BEGIN {
    FS = OFS = "\t"
    while ((getline l < RULES) > 0) {
        if (l ~ /^#/ || l == "") continue
        split(l, a, "\t")
        if (a[3] == "why") { nw++; wf[nw] = a[1]; wo[nw] = a[2]; wr[nw] = a[5] }
        else { nr++; rf[nr] = a[1]; ro[nr] = a[2]; rfd[nr] = a[4]; rr[nr] = a[5] }
    }
    close(RULES)
}
FNR == 1 { scope = "std"; if (FILENAME ~ /_libraries[.]tsv$/) scope = "libraries"; else if (FILENAME ~ /topics[.]tsv$/) scope = "topics"; next }
{
    st = $11; why = ""
    if (match($13, /(^|; )vwhy=[^;]*/)) { why = substr($13, RSTART, RLENGTH); sub(/^.*vwhy=/, "", why); why = tolower(why) }
    cls = ""
    if (st == "blocked" || st == "stub" || (st == "subset" && why != "")) cls = "doc"
    else if (st == "unmapped") cls = "proj"
    if (cls == "") next
    feat = ""; own = ""
    if (cls == "doc" && why != "") for (i = 1; i <= nw; i++) if (why ~ wr[i]) { feat = wf[i]; own = wo[i]; break }
    if (feat == "") {
        for (i = 1; i <= nr; i++) {
            v = (rfd[i] == "sig") ? $6 : (rfd[i] == "name") ? $4 : (rfd[i] == "unit") ? $3 : (rfd[i] == "kind") ? $5 : (rfd[i] == "area") ? $8 : (rfd[i] == "lang") ? $2 : $13
            if (v ~ rr[i]) { feat = rf[i]; own = ro[i]; break }
        }
    }
    if (feat == "") { feat = "other"; own = "std" }
    print $1, $2, scope, $3, $8, st, cls, feat, own
}
