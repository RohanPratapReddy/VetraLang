# extract.awk : one row per normative item of a markdown specification (POSIX awk).
# Usage: awk -v prefix=ms -v doc=memory-safety.md -v prev=PREVTSV -f extract.awk SPEC.md
# Output (tab separated, 10 columns, no header): id doc section title kind requirement module status test notes (the last four empty; fill.awk completes them).
# Items: table data rows, list items, normative paragraph lines, notes of the form "> **PENDING|RESOLVED|Decision|Convention", code lines that declare
# a function, struct, enum, error constant, enum member or test. Ids are ms:<section>:<n>: the key of a row (section, kind, first 100 letters and digits)
# is looked up in the previous ledger first, a new key takes the next free number of its section (append only).
function clean(s) {
    gsub(/\t/, " ", s); gsub(/\*\*/, "", s); gsub(/`/, "", s); gsub(/\r/, "", s)
    sub(/^[ ]+/, "", s); sub(/[ ]+$/, "", s); gsub(/[ ]+/, " ", s)
    return s
}
function norm(s,   r) { r = tolower(s); gsub(/[^a-z0-9]/, "", r); return substr(r, 1, 100) }
function emit(kind, title, req,   key, id, n, sec) {
    sec = cursec
    title = clean(title); req = clean(req)
    if (length(title) > 90) title = substr(title, 1, 87) "..."
    if (length(req) > 600) req = substr(req, 1, 597) "..."
    if (title == "" && req == "") return
    key = sec SUBSEP kind SUBSEP norm(title req)
    while (key in used) key = key "#"
    used[key] = 1
    if (key in known) id = known[key]
    else { n = (maxn[sec] + 1); maxn[sec] = n; id = prefix ":" sec ":" n }
    print id "\t" doc "\t" sec "\t" title "\t" kind "\t" req "\t\t\t\t"
}
function narrative(s) { return s ~ /(MUST|SHALL|[Nn]ever|[Ff]orbidden|[Rr]ejected|[Mm]ust |[Ii]nvariant|exactly|[Oo]nly |[Rr]equired|[Aa]lways)/ }
BEGIN {
    FS = "\n"
    if (prev != "") {
        while ((getline line < prev) > 0) {
            nf = split(line, f, "\t")
            if (nf < 6 || f[2] != doc) continue
            kk = f[3] SUBSEP f[5] SUBSEP norm(f[4] f[6])
            while (kk in known) kk = kk "#"
            known[kk] = f[1]
            m = f[1]; sub(/^[a-z]+:/, "", m); sub(/^[^:]*:/, "", m)
            if (m + 0 > maxn[f[3]]) maxn[f[3]] = m + 0
        }
        close(prev)
    }
    cursec = "0"; intable = 0; infence = 0; sectitle = ""
}
{
    line = $0
    if (line ~ /^```/) { infence = !infence; fenceinfo = line; next }
    if (infence) {
        if (fenceinfo ~ /mermaid/) next
        t = line; sub(/^[ ]+/, "", t)
        if (t ~ /^\$(async )?\$?fn:/ || t ~ /^\$async \$fn:/) { sig = t; sub(/[ ]*\{[ ]*$/, "", sig); nm = sig; sub(/^[^"]*"/, "", nm); sub(/".*$/, "", nm); emit("api", nm, sig); next }
        if (t ~ /^\$(struct|enum|stmac)[: ]/) { nm = t; sub(/^\$[a-z]+:[ ]*/, "", nm); sub(/[ {:].*$/, "", nm); emit("type", nm, t); next }
        if (t ~ /^\$(test|bench|fuzz)[:(]/) { nm = t; sub(/^\$[a-z]+:[ ]*"/, "", nm); sub(/".*$/, "", nm); emit("test_obligation", nm, t); next }
        if (t ~ /^\$const: *Vmem[A-Za-z]* +(ERR_|[A-Z][A-Za-z]+Error)/) { nm = t; sub(/^\$const: *[A-Za-z]+ +/, "", nm); sub(/ .*$/, "", nm); emit("error", nm, t); next }
        if (t ~ /^ERR_[A-Z_]+[ ]*(=|,)/) { nm = t; sub(/[ =,].*$/, "", nm); emit("error", nm, t); next }
        next
    }
    if (line ~ /^#+ /) {
        intable = 0
        h = line; sub(/^#+ +/, "", h)
        if (h ~ /^[0-9]+(\.[0-9]+)*\.? /) { s = h; sub(/ .*$/, "", s); sub(/\.$/, "", s); cursec = s; sectitle = h }
        else { sectitle = h; if (line ~ /^# /) cursec = "0" }
        next
    }
    if (cursec == "0") next
    if (line ~ /^\|/) {
        if (line ~ /^\|[ :|-]+\|?[ ]*$/) { intable = 2; next }
        l = line; gsub(/\\\|/, "\001", l); sub(/^\|/, "", l); sub(/\|[ ]*$/, "", l)
        n = split(l, c, "|")
        for (i = 1; i <= n; i++) { gsub(/\001/, "|", c[i]); c[i] = clean(c[i]) }
        if (!intable || intable == 0) { intable = 1; hdr = tolower(c[1]); next }
        if (intable == 1) next
        kind = "table"
        if (hdr ~ /^code$/) kind = "error"
        else if (hdr ~ /diagnostic/) kind = "diagnostic"
        else if (hdr ~ /^(id|ids)$/) kind = "invariant"
        else if (hdr ~ /symbol|intrinsic/) kind = "api"
        else if (hdr ~ /^(area|group)$/) kind = "test_obligation"
        else if (hdr ~ /^type$/) kind = "type"
        else if (hdr ~ /^key$/) kind = "rule"
        if (sectitle ~ /[Oo]pen items/) kind = "open_item"
        req = ""; for (i = 2; i <= n; i++) req = req (i > 2 ? " | " : "") c[i]
        emit(kind, c[1], req)
        next
    }
    intable = 0
    if (line ~ /^[ ]*$/) next
    t = line; sub(/^[ ]+/, "", t)
    if (t ~ /^> \*\*(PENDING|RESOLVED|Decision|Convention)/) {
        k = (t ~ /PENDING/) ? "open_item" : "rule"
        ti = t; sub(/^> /, "", ti); ti = clean(ti); sub(/[:.].*$/, "", ti)
        emit(k, ti, substr(t, 3)); next
    }
    if (t ~ /^>/) next
    if (t ~ /^([-*]|[0-9]+\.) /) {
        b = t; sub(/^([-*]|[0-9]+\.) +/, "", b)
        if (b ~ /^\*\*(Mechanism|Exposure here|Already protected)/) next
        kind = "rule"
        if (b ~ /^\*\*MSX-[0-9]+/) { ti = b; sub(/^\*\*/, "", ti); sub(/\*\*.*$/, "", ti); sub(/:$/, "", ti); emit("rule", ti, b); next }
        if (sectitle ~ /[Oo]pen items/) kind = "open_item"
        else if (b ~ /^\*\*Verification obligations/ || sectitle ~ /[Vv]erification/) kind = "test_obligation"
        ti = b; sub(/^\*\*/, "", ti); sub(/\*\*.*$/, "", ti); sub(/[:.].*$/, "", ti); if (ti == "" || length(ti) > 70) { ti = b; ti = substr(ti, 1, 60) }
        emit(kind, ti, b); next
    }
    if (narrative(t)) {
        ti = substr(clean(t), 1, 60); sub(/[.:].*$/, "", ti)
        emit("rule", ti, t)
    }
}
