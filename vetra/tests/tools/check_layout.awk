# check_layout.awk : compare the vetra tree with the tables of the scaffolding document (run by check_layout.sh).
# Variables: scaf (scaffolding markdown), inv (inventory: "f <path>" or "d <path>/" per entry, relative to the vetra directory),
# digits (layout_digit_names.table), allow (layout.allow), dmp (file with "<path>" lines that mention the notes folder),
# empty (file with "<path>" lines of the empty files), complete (0/1).
# Expectations come from the module tables of section 3 (a row's target column) and the file entries of the directory tree of section 2.
# Output: "<CODE> <path>" lines (sorted by the caller): MISSING (only counted unless complete=1), EXTRAFILE, EXTRADIR, CASE, DIGITS, DMPREF,
# PYFILE (a Python file), CFILE (a C source or header), KEBAB (a hyphen in the last name of a path), STRAYROOT (a file directly in the
# vetra directory other than README.md), EMPTYFILE (a 0-byte file outside tests/).
function brace(s, out,   m, pre, body, post, n, a, i, k) {
    if (match(s, /\{[^{}]*\}/) == 0) { out[++k_out] = s; return }
    pre = substr(s, 1, RSTART - 1); body = substr(s, RSTART + 1, RLENGTH - 2); post = substr(s, RSTART + RLENGTH)
    n = split(body, a, ",")
    for (i = 1; i <= n; i++) brace(pre a[i] post, out)
}
function addexp(p,   c, n, a, i, x) {
    sub(/^vetra\//, "", p)
    if (p ~ /\*/) { eg[p] = 1; return }
    if (p ~ /\/$/) { ed[p] = 1; return }
    ef[p] = 1
    n = split(p, a, "/"); x = ""
    for (i = 1; i <= n; i++) { comp[a[i]] = 1 }
}
function glob_re(g,   r, i, c) {
    r = "^"
    for (i = 1; i <= length(g); i++) { c = substr(g, i, 1)
        if (c == "*") r = r ".*"; else if (index(".+()[]{}|^$?\\", c) > 0) r = r "\\" c; else r = r c }
    return r "$"
}
function allowed(code, p,   i) {
    for (i = 1; i <= na; i++) if ((acode[i] == code || acode[i] == "*") && index(p, apath[i]) == 1) return 1
    return 0
}
function provisional(p) { return p ~ /^std\/graphs\/src\/(tree|shadow|gen)\// || p ~ /^std\/math\/src\/lookup\// }
BEGIN {
    srt = "LC_ALL=C sort"
    while ((getline l < digits) > 0) { if (l ~ /^#/ || l ~ /^[ \t]*$/) continue; nd++; dtok[nd] = l }
    close(digits)
    while ((getline l < allow) > 0) { if (l ~ /^#/ || l ~ /^[ \t]*$/) continue; split(l, a, "|"); na++; acode[na] = a[1]; apath[na] = a[2] }
    close(allow)
    while ((getline l < empty) > 0) emptyf[l] = 1
    close(empty)
    while ((getline l < dmp) > 0) dmpf[l] = 1
    close(dmp)
    sec = ""; indir = ""; intree = 0
    while ((getline l < scaf) > 0) {
        if (l ~ /^# 2\. /) { intree = 1; continue }
        if (l ~ /^# 3\. /) { intree = 0 }
        if (intree) {
            if (l ~ /^```/) { treeopen = !treeopen; continue }
            if (!treeopen) continue
            if (l ~ /^vetra\/$/) continue
            if (l ~ /^[ \342\224\200-\277]*$/) continue
            # the name starts at the first character that is not part of the drawing; each level is four columns
            t = l; pos = 0; depth = 0
            while (1) { if (substr(t, 1, 1) == " ") { t = substr(t, 2); pos++ } else if (substr(t, 1, 2) == "\342\224") { t = substr(t, 4); pos++ } else break }
            # count drawing characters of the prefix: depth = prefix length / 4 (multi-byte box characters count as one each)
            depth = int(pos / 4)
            name = t; sub(/[ \t].*/, "", name)
            if (name == "" || name ~ /^#/) continue
            stack[depth] = name
            p = ""; for (i = 0; i <= depth; i++) p = p stack[i]
            for (k = depth + 1; k < 20; k++) delete stack[k]
            if (name ~ /\.vtra$/ && p ~ /^(compiler|cli|engines|std|non_std|engine_controls|data|examples)\// && p !~ /\*/) { tf[p] = 1; if (!provisional(p)) addexp(p) }
            if (name ~ /\/$/) { }
            continue
        }
        if (l ~ /^### .*->/ && match(l, /`vetra\/[^`]*\/`/)) { indir = substr(l, RSTART + 7, RLENGTH - 8); mod = 1; continue }
        if (l ~ /^## 3\.[1-5]/ || l ~ /^# /) { if (l !~ /^### /) indir = "" }
        if (l ~ /^### / && l !~ /->/) indir = ""
        if (l ~ /^## 3\.6/ || l ~ /^# [4-9]\./) stopt = 1
        if (stopt || l !~ /^\| \[/) continue
        if (l ~ /^## /) continue
        n = split(l, col, "|"); cell = col[3]
        if (indir != "" && cell ~ /^ *`[A-Za-z0-9_]+\.vtra` *$/) { gsub(/[ `]/, "", cell); addexp(indir cell); continue }
        m = split(cell, q, "`")
        for (i = 2; i <= m; i += 2) {
            tok = q[i]
            if (tok !~ /^[A-Za-z_][A-Za-z0-9_.\/*{},-]*$/) continue
            if (tok !~ /(\.vtra|\.vtramk|\.yml)$/ && tok !~ /\/$/) continue
            k_out = 0; delete outl; brace(tok, outl)
            for (j = 1; j <= k_out; j++) addexp(outl[j])
        }
    }
    close(scaf)
    # inventory
    while ((getline l < inv) > 0) {
        kind = substr(l, 1, 1); p = substr(l, 3)
        if (kind == "f") { nfile++; files[nfile] = p; fset[p] = 1 } else { ndir++; dirs[ndir] = p }
    }
    close(inv)
    # missing
    missing = 0
    for (p in ef) if (!(p in fset) && !((substr(p, 1, length(p) - 5) "/vpi.vtra") in fset) && !allowed("MISSING", p)) { missing++; if (complete) print "MISSING " p | srt }
    for (p in eg) { if (allowed("MISSING", p)) continue; re = glob_re(p); ok = 0; for (i = 1; i <= nfile && !ok; i++) if (files[i] ~ re) ok = 1; if (!ok) { missing++; if (complete) print "MISSING " p | srt } }
    for (p in ed) { ok = 0; for (i = 1; i <= nfile && !ok; i++) if (index(files[i], p) == 1) ok = 1; if (!ok && !allowed("MISSING", p)) { missing++; if (complete) print "MISSING " p | srt } }
    # extra module files
    for (i = 1; i <= nfile; i++) {
        p = files[i]
        if (p !~ /\.vtra$/ || p !~ /^(compiler|cli|engines|std|non_std|engine_controls)\//) continue
        if (provisional(p) || (p in ef) || (p in tf)) continue
        ok = 0
        for (g in eg) if (p ~ glob_re(g)) { ok = 1; break }
        if (!ok) for (d in ed) if (index(p, d) == 1) { ok = 1; break }
        if (!ok) { n = split(p, a, "/"); x = a[1]; for (j = 2; j < n && !ok; j++) { x = x "/" a[j]; if (((x ".vtra") in ef) || ((x ".vtra") in tf)) ok = 1 } }
        if (!ok && !allowed("EXTRAFILE", p)) print "EXTRAFILE " p | srt
    }
    # top-level folders
    for (i = 1; i <= ndir; i++) {
        p = dirs[i]; if (p ~ /\/.*\//) continue
        if (!(p in topok) && !allowed("EXTRADIR", p)) { top = p; sub(/\/$/, "", top); if (!(top in comp) && top !~ /^(bootstrap|tests|examples|data|engine_controls|compiler|cli|engines|std|non_std)$/) print "EXTRADIR " p | srt }
    }
    # case collisions
    for (i = 1; i <= nfile; i++) { lp = tolower(files[i]); if (lp in lcase && lcase[lp] != files[i]) { if (!allowed("CASE", files[i])) { print "CASE " files[i] | srt; print "CASE " lcase[lp] | srt } } else lcase[lp] = files[i] }
    # digits in names inside the checked roots
    for (i = 1; i <= nfile + ndir; i++) {
        p = (i <= nfile) ? files[i] : dirs[i - nfile]
        if (p !~ /^(compiler|cli|engines|std|non_std|engine_controls|data|examples)\// && p !~ /^tests\//) continue
        n = split(p, a, "/")
        for (j = 1; j <= n; j++) {
            s = tolower(a[j]); if (s == "" || (a[j] in comp)) continue
            sub(/\.[a-z]+$/, "", s)
            for (k = 1; k <= nd; k++) while ((x = index(s, dtok[k])) > 0) s = substr(s, 1, x - 1) "_" substr(s, x + length(dtok[k]))
            if (s ~ /[0-9]/ && !allowed("DIGITS", p)) { print "DIGITS " p | srt; break }
        }
    }
    # file kinds and names over the whole tree
    for (i = 1; i <= nfile + ndir; i++) {
        p = (i <= nfile) ? files[i] : dirs[i - nfile]
        pq = p; sub(/\/$/, "", pq); plast = pq; sub(/^.*\//, "", plast)
        if (i <= nfile && p ~ /\.(py|pyc|pyw)$/ && !allowed("PYFILE", p)) print "PYFILE " p | srt
        if (i <= nfile && p ~ /\.(c|h|cc|cpp|cxx|hpp)$/ && !allowed("CFILE", p)) print "CFILE " p | srt
        if (index(plast, "-") > 0 && !allowed("KEBAB", p)) print "KEBAB " p | srt
        if (i <= nfile && p !~ /\// && p != "README.md" && !allowed("STRAYROOT", p)) print "STRAYROOT " p | srt
    }
    for (p in emptyf) if (p !~ /^tests\// && !allowed("EMPTYFILE", p)) print "EMPTYFILE " p | srt
    for (p in dmpf) if (!allowed("DMPREF", p)) print "DMPREF " p | srt
    print "#missing " missing | srt
    close(srt)
    exit 0
}
