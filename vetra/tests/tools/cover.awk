# cover.awk : checks one to six and eight to eleven of the traceability gate (cover.sh runs it and adds the example check).
# Inputs are given as -v variables naming files (see cover.sh): sections, rules, files, rungs, waves, planned, exports, decls, codes,
# vout (violations output), scope (wave number or 0 for all), curwave (current wave number, 0 when unknown).
# Violation codes (one line each in vout, "<CODE> <where> <detail>"):
#   BADRULE UNMAPPED NOMODULE NOTEST ORPHAN ORPHANMODULE BADINFO MISSINGSYM MISSINGCODE STALEPARTIAL GATEOPEN SUMMARY
function wnum(w) { w = substr(w, 2); return w + 0 }
function viol(code, where, detail) { nviol++; vcount[code]++; v[nviol] = code " " where (detail == "" ? "" : " " detail) }
function glob_re(g,   r, i, c) {
    r = "^"
    for (i = 1; i <= length(g); i++) {
        c = substr(g, i, 1)
        if (c == "*") r = r ".*"; else if (c == "?") r = r "."
        else if (index(".+()[]{}|^$\\", c) > 0) r = r "\\" c
        else r = r c
    }
    return r "$"
}
function path_exists(p,   i, re) {
    if (p ~ /\/$/) { for (i = 1; i <= nf; i++) if (index(fl[i], p) == 1) return 1; return 0 }
    if (p ~ /[*?]/) { re = glob_re(p); for (i = 1; i <= nf; i++) if (fl[i] ~ re) return 1; return 0 }
    return (p in fset)
}
function under(path, owner,   re, d, k) {
    # is file path a member of the module / folder / glob named owner (a part of a module counts)
    if (owner ~ /\/$/) return index(path, owner) == 1
    if (owner ~ /[*?]/) { re = glob_re(owner); if (path ~ re) return 1 }
    else if (path == owner) return 1
    if (owner ~ /\.vtra$/) { d = owner; sub(/\.vtra$/, "/", d); if (index(path, d) == 1) return 1 }
    return 0
}
function find_rule(sid, stem,   i, r, n) {
    n = nrd[stem]
    for (i = 1; i <= n; i++) { r = rdoc[stem, i]; if (sid ~ rre[r]) return r }
    return 0
}
function bucket(st) {
    if (st == "done") return "done"; if (st == "partial") return "partial"; if (st == "informative") return "informative"
    if (st ~ /^gated:/) return "gated"; if (st ~ /^external:/) return "external"
    return "done"
}
BEGIN {
    srt = "LC_ALL=C sort"
    FS = "|"
    while ((getline line < rungs) > 0) { if (line ~ /^#/ || line ~ /^[ \t]*$/) continue; split(line, a, "|"); rg[a[1]] = 1; ravail[a[1]] = (a[2] == "available") }
    close(rungs)
    while ((getline line < waves) > 0) { if (line ~ /^#/ || line ~ /^[ \t]*$/) continue; split(line, a, "|"); dwave[a[1]] = a[2] }
    close(waves)
    while ((getline line < planned) > 0) { if (line ~ /^#/ || line ~ /^[ \t]*$/) continue; split(line, a, "|"); plan_ok[a[1]] = 1 }
    close(planned)
    while ((getline line < files) > 0) { nf++; fl[nf] = line; fset[line] = 1 }
    close(files)
    # sections
    while ((getline line < sections) > 0) {
        split(line, a, "\t"); id = a[1]; st = id; sub(/#.*/, "", st)
        nsec++; sid[nsec] = id; sstem[nsec] = st; stags[nsec] = a[6]
        if (!(st in docseen)) { docseen[st] = 1; ndoc++; docs[ndoc] = st }
        dsections[st]++
    }
    close(sections)
    # which docs are in scope
    for (i = 1; i <= ndoc; i++) {
        s = docs[i]; w = (s in dwave) ? dwave[s] : "W8"
        inscope[s] = (scope == 0 || wnum(w) <= scope)
    }
    # rules
    nr = 0
    while ((getline line < rules) > 0) {
        n = split(line, f, "|")
        loc = f[1]
        if (n != 9) { viol("BADRULE", loc, "need eight fields, found " (n - 1)); continue }
        st = f[2]
        if (f[8] !~ /^(done|partial|informative|gated:G[0-9a-z]+|external:.+)$/) { viol("BADRULE", loc, "status " f[8]); continue }
        if (f[4] !~ /^(auto|normative|example|table|errors|informative|gated-by-heading|informative:.+)$/) { viol("BADRULE", loc, "kind " f[4]); continue }
        if (f[9] !~ /^[A-E]$/) { viol("BADRULE", loc, "lane " f[9]); continue }
        if (f[8] ~ /^gated:/) { g = f[8]; sub(/^gated:/, "", g); if (!(g in rg)) { viol("BADRULE", loc, "unknown rung " g); continue } }
        nr++
        rloc[nr] = loc; rst[nr] = st; rglob[nr] = f[3]; rre[nr] = glob_re(f[3]); rkind[nr] = f[4]; rmod[nr] = f[5]; rsym[nr] = f[6]; rtest[nr] = f[7]; rstat[nr] = f[8]
        allmod[f[5]] = 1
        if (!(st in docseen)) { viol("ORPHAN", loc, "unknown document " st); rdead[nr] = 1; continue }
        if (!inscope[st]) { rskip[nr] = 1; continue }
        nrd[st]++; rdoc[st, nrd[st]] = nr
    }
    close(rules)
    # sections to rules (check one and two)
    for (i = 1; i <= nsec; i++) {
        st = sstem[i]
        if (!inscope[st]) continue
        r = find_rule(sid[i], st)
        if (r == 0) { cnt[st, "unmapped"]++; viol("UNMAPPED", sid[i], ""); continue }
        used[r]++
        b = bucket(rstat[r]); cnt[st, b]++
        if (rstat[r] == "informative" && index("," stags[i] ",", ",informative,") == 0 && rkind[r] !~ /^informative:.+/)
            viol("BADINFO", sid[i], "rule " rloc[r] " marks a section informative that is tagged " stags[i])
        secrule[sid[i]] = r
    }
    # per-rule checks (three, four, five, ten)
    for (r = 1; r <= nr; r++) {
        if (rdead[r] || rskip[r]) continue
        if (!(r in used)) { viol("ORPHAN", rloc[r], "section glob " rglob[r] " matches no section"); continue }
        if (rstat[r] == "informative") continue
        pl = (rstat[r] ~ /^(gated|external):/)
        if (!path_exists(rmod[r]) && !(pl && (rmod[r] in plan_ok))) viol("NOMODULE", rloc[r], rmod[r])
        t = "tests/" rtest[r] "/"
        if (!path_exists(t) && !(pl && (rtest[r] in plan_ok))) viol("NOTEST", rloc[r], rtest[r])
        if (rstat[r] == "partial" && curwave > 0 && wnum((rst[r] in dwave) ? dwave[rst[r]] : "W8") < curwave)
            viol("STALEPARTIAL", rloc[r], "owned by " ((rst[r] in dwave) ? dwave[rst[r]] : "W8") ", current " curwave)
        if (rstat[r] ~ /^gated:/) { g = rstat[r]; sub(/^gated:/, "", g); if (ravail[g]) viol("GATEOPEN", rloc[r], g " is available") }
        okrule[r] = 1
    }
    # six: reverse check
    for (i = 1; i <= nf; i++) {
        p = fl[i]
        if (p !~ /\.vtra$/ || p !~ /^(std\/[^\/]+\/src\/|cli\/src\/|engines\/[^\/]+\/(src|rules)\/)/) continue
        hit = 0
        for (m in allmod) if (under(p, m)) { hit = 1; break }
        if (!hit) viol("ORPHANMODULE", p, "")
    }
    # symbols declared per module (owner = each distinct module path of the doc rules)
    while ((getline line < decls) > 0) { split(line, a, "|"); dpath[++nd] = a[1]; dsym[nd] = a[2] }
    close(decls)
    while ((getline line < codes) > 0) { split(line, a, "|"); tokp[a[2]] = tokp[a[2]] "\n" a[1] "\n" }
    close(codes)
    # eight and nine
    while ((getline line < exports) > 0) {
        n = split(line, a, "|"); kind = a[1]; st = a[2]; id = a[3]
        if (!(st in docseen) || !inscope[st]) continue
        if (!(id in secrule)) continue
        r = secrule[id]
        if (rstat[r] == "informative" || rstat[r] ~ /^gated:/) continue
        if (kind == "X") {
            sym = a[5]; ok = 0
            for (j = 1; j <= nrd[st] && !ok; j++) {
                rr = rdoc[st, j]
                if (rstat[rr] == "informative") continue
                for (k = 1; k <= nd; k++) if (dsym[k] == sym && under(dpath[k], rmod[rr])) { ok = 1; break }
            }
            if (!ok) viol("MISSINGSYM", id, a[4] ":" sym)
        } else if (kind == "E" || kind == "N") {
            code = a[4]; ok = 0
            n2 = split(tokp[code], tp, "\n")
            for (k = 1; k <= n2 && !ok; k++) {
                if (tp[k] == "") continue
                for (j = 1; j <= nrd[st] && !ok; j++) {
                    rr = rdoc[st, j]
                    if (rstat[rr] == "informative") continue
                    if (under(tp[k], rmod[rr]) || index(tp[k], "tests/" rtest[rr] "/") == 1) ok = 1
                }
            }
            if (!ok) viol("MISSINGCODE", id, code)
        }
    }
    close(exports)
    # eleven: summary
    split("done partial gated informative external unmapped", cats, " ")
    total = 0
    for (i = 1; i <= ndoc; i++) {
        s = docs[i]; if (!inscope[s]) continue
        w = (s in dwave) ? dwave[s] : "W8"; t = 0; line = ""
        for (c = 1; c <= 6; c++) { x = cnt[s, cats[c]] + 0; t += x; line = line " " cats[c] "=" x; wc[w, cats[c]] += x; ac[cats[c]] += x }
        if (t != dsections[s]) viol("SUMMARY", s, "counted " t " of " dsections[s])
        if (cnt[s, "unmapped"] > 0) uncovered++
        scope_docs++; total += t; wcount[w] += t
        sumline[++ns] = "summary doc " s " " w line " total=" t
        wused[w] = 1
    }
    for (i = 1; i <= ns; i++) print sumline[i] | srt

    for (w in wused) {
        line = ""; for (c = 1; c <= 6; c++) line = line " " cats[c] "=" (wc[w, cats[c]] + 0)
        print "summary wave " w line " total=" wcount[w] | srt
    }

    line = ""; for (c = 1; c <= 6; c++) line = line " " cats[c] "=" (ac[cats[c]] + 0)
    print "summary all" line " total=" total | srt
    print "summary headings " total | srt
    print "summary docs " scope_docs " uncovered " (uncovered + 0) | srt
    for (i = 1; i <= nviol; i++) print v[i] > vout
    close(vout)
    for (c in vcount) print "count " c " " vcount[c] | srt

    print "#violations " nviol | srt; close(srt)
    exit 0
}
