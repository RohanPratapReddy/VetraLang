# status_gaps.awk : per-name checklists of the GAPS.md files (POSIX awk). Input: every GAPS.md under STD (paths relative to STD, so that the module is the folder).
# A table row names items in backticks; the status of an item is the status cell of the row, switched by the status words that precede it inside the notes
# (done, subset, stub, blocked, blocked-by-*, not built, not implemented, out of scope, deliberate). Output: module<TAB>token<TAB>status<TAB>reason
# status in: done subset stub blocked oos. reason = the status phrase plus the plain text of its segment (backticked names removed, 160 characters).
BEGIN { FS = "|" }
FNR == 1 { m = FILENAME; if (index(m, STD "/") == 1) m = substr(m, length(STD) + 2); sub(/\/?GAPS\.md$/, "", m) }
function stat_of(w,   x) {
    x = tolower(w)
    if (x ~ /^(done|built|complete)/) return "done"
    if (x ~ /^(subset|partial)/) return "subset"
    if (x ~ /^stub/) return "stub"
    if (x ~ /^(blocked|not built|not implemented|unsupported|missing)/) return "blocked"
    if (x ~ /^(out[- ]of[- ]scope|deliberate|rejected)/) return "oos"
    return ""
}
function flush_seg(   i, r, cur) {
    if (nseg > 0 && segstat != "") {
        cur = ""
        for (i = nseg; i >= 1; i--) {
            cur = tail[i] " " cur
            r = segkw " " cur; gsub(/[ \t]+/, " ", r); gsub(/;/, ",", r); r = substr(r, 1, 160)
            printf "%s\t%s\t%s\t%s\n", m, segtok[i], segstat, r
        }
    }
    nseg = 0; segtxt = ""
}
function add_tokens(c,   n, a, i, t) {
    n = split(c, a, /[ \t,]+/)
    for (i = 1; i <= n; i++) {
        t = a[i]; sub(/\(.*$/, "", t); sub(/[;:.]+$/, "", t)
        if (t ~ /^[A-Za-z_][A-Za-z0-9_]*(([.]|::)[A-Za-z_][A-Za-z0-9_]*)*$/ && length(t) > 1) { segtok[++nseg] = t; tail[nseg] = "" }
    }
}
function scan(text, st0, kw0,   s, pre, tok, kw) {
    segstat = st0; segkw = kw0; nseg = 0; segtxt = ""
    s = text
    while (match(s, /`[^`]+`|blocked-by-[a-z]+( [0-9][0-9a-z]*)?|blocked|not built|not implemented|stubs?|out of scope|out-of-scope|deliberate|subset|done/)) {
        pre = substr(s, 1, RSTART - 1); tok = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH)
        segtxt = segtxt " " pre
        if (nseg > 0) tail[nseg] = tail[nseg] " " pre
        if (substr(tok, 1, 1) == "`") add_tokens(substr(tok, 2, length(tok) - 2))
        else if (stat_of(tok) != "") { flush_seg(); segstat = stat_of(tok); segkw = tok }
    }
    segtxt = segtxt " " s
    if (nseg > 0) tail[nseg] = tail[nseg] " " s
    flush_seg()
}
/^\|/ {
    if ($0 ~ /^\| *:?-+/) next
    n = NF - 1
    if (n < 3) next
    rs = ""; rk = ""; sc = 0
    for (i = 3; i <= (n < 5 ? n : 5); i++) {
        c = $i; gsub(/^[ \t]+|[ \t]+$/, "", c); gsub(/[*_]/, "", c)
        if (stat_of(c) != "" && length(c) < 40) { rs = stat_of(c); rk = c; sc = i; break }
    }
    c1 = $2
    txt = ""
    for (i = 3; i <= n; i++) if (i != sc) txt = txt " | " $i
    gsub(/`/, "", txt)
    # name cell: tokens get the row status, the notes of the row are their reason
    segstat = rs; segkw = rk; nseg = 0; segtxt = ""
    s = c1
    while (match(s, /`[^`]+`/)) { add_tokens(substr(s, RSTART + 1, RLENGTH - 2)); s = substr(s, RSTART + RLENGTH) }
    for (i = 1; i <= nseg; i++) tail[i] = txt
    flush_seg()
    txt = ""
    for (i = 3; i <= n; i++) if (i != sc) txt = txt " | " $i
    scan(txt, rs, rk)
}
