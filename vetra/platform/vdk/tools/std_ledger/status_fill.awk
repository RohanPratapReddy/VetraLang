# status_fill.awk : the status tool of the std ledger (POSIX awk). Reads the ledger file twice (pass one: unit to module votes), writes it once with the columns
# vetra_module, vetra_name, status, test, notes recomputed from evidence. Never reorders or removes rows. The columns are a function of the committed inputs only
# (not of the previous statuses), so a second run gives the same file. Evidence tiers, strongest first:
#   export     a definition ($fn, $const, $struct, $enum, $trait, $static, enumerator) that the module exports (index DEFS) under a candidate name
#   test       a file of tests/stdlib that mentions that name (index TESTS): export + test = built, export alone = subset with vstat=...no-test
#   stub       the definition is a registered stub (body names NOT_IMPLEMENTED) or the checklist says stub: status stub
#   checklist  GAPS.md names the candidate with stub, blocked or out of scope (index GAPS), or a doc mapping table row (index DOCMAP) carries a stub or blocked status
#   rule       out_of_scope.table: out of scope by design
# Candidates (names are proposals, never evidence by themselves): see the README section "Status tool".
BEGIN {
    FS = OFS = "\t"
    while ((getline l < DEFS) > 0) {
        n = split(l, a, "\t")
        if (a[1] == "A") allm[a[2]] = 1
        else if (a[1] == "X") expm[a[2] SUBSEP a[3]] = 1
        else if (a[1] == "D") { nd++; dmod[nd] = a[2]; dname[nd] = a[3]; dkind[nd] = a[4]; dpart[nd] = a[5]; dstub[nd] = a[6] }
    }
    close(DEFS)
    for (i = 1; i <= nd; i++) {
        m = dmod[i]; nm = dname[i]
        ex = ((m in allm) || ((m SUBSEP nm) in expm) || !hasexp(m)) ? 1 : 0
        k = m SUBSEP nm
        if (!(k in pk)) { pk[k] = dkind[i] "\t" dpart[i] "\t" dstub[i] "\t" ex; if (nm in bn) bn[nm] = bn[nm] " " m; else bn[nm] = m; nmods[nm]++ }
        else { split(pk[k], pp, "\t"); if (pp[4] == 0 && ex == 1) pk[k] = dkind[i] "\t" dpart[i] "\t" dstub[i] "\t1"; else if (dstub[i] == 0 && pp[3] == 1 && pp[4] == ex) pk[k] = dkind[i] "\t" dpart[i] "\t0\t" ex }
    }
    for (i = 1; i <= nd; i++) if (dkind[i] == "fn" && index(dname[i], "_") > 2) { pf = substr(dname[i], 1, index(dname[i], "_") - 1); pc[dmod[i] SUBSEP pf]++; pt[dmod[i]]++; if (!((dmod[i] SUBSEP pf) in pseen)) { pseen[dmod[i] SUBSEP pf] = 1; pl[dmod[i]] = pl[dmod[i]] " " pf } }
    for (m in pt) { nn = split(pl[m], pa, " "); best = ""; bc = 0; for (j = 1; j <= nn; j++) { c = pc[m SUBSEP pa[j]]; if (c > bc || (c == bc && pa[j] < best)) { best = pa[j]; bc = c } } if (bc >= 0.4 * pt[m] && bc >= 3) mpfx[m] = best }
    while ((getline l < GAPS) > 0) {
        split(l, a, "\t")
        k = a[1] SUBSEP a[2]
        if (!(k in gs)) { gs[k] = a[3]; gr[k] = a[4] }
        if (!(a[2] in gg)) { gg[a[2]] = a[3]; gm[a[2]] = a[1]; grr[a[2]] = a[4] }
        n = split(a[2], q, /[.]|::/)
        if (n > 1) { k = a[1] SUBSEP q[n]; if (!(k in gs)) { gs[k] = a[3]; gr[k] = a[4] } }
    }
    close(GAPS)
    while ((getline l < TESTS) > 0) { split(l, a, "\t"); tt[a[1] SUBSEP a[2]] = a[3] }
    close(TESTS)
    while ((getline l < DOCMAP) > 0) {
        split(l, a, "\t"); k = a[1] SUBSEP a[2]
        if (!(k in dmv)) { dmv[k] = a[3]; dms[k] = a[4] }
    }
    close(DOCMAP)
    while ((getline l < OOS) > 0) {
        if (l ~ /^#/ || l == "") continue
        split(l, a, "\t"); no++; ol[no] = a[1]; ou[no] = a[2]; on[no] = a[3]; oa[no] = a[4]; oz[no] = a[5]; or_[no] = a[6]
    }
    close(OOS)
    pass = 1
}
function hasexp(m,   k) { if (!(m in hx)) { hx[m] = 0; for (k in expm) { split(k, kk, SUBSEP); hx[kk[1]] = 1 } } return hx[m] }
function snake(s,   r) {
    if (s in sn) return sn[s]
    r = s
    gsub(/[^A-Za-z0-9_]+/, "_", r)
    if (r ~ /[a-z0-9][A-Z]|[A-Z][A-Z][a-z]/) {
        while (match(r, /[a-z0-9][A-Z]/)) r = substr(r, 1, RSTART) "_" substr(r, RSTART + 1)
        while (match(r, /[A-Z][A-Z][a-z]/)) r = substr(r, 1, RSTART) "_" substr(r, RSTART + 1)
    }
    r = tolower(r); gsub(/_+/, "_", r); sub(/^_/, "", r); sub(/_$/, "", r)
    sn[s] = r
    return r
}
function addq(c, src) { if (c != "" && !(c in qs)) { qs[c] = 1; Q[++nq] = c; QS[nq] = src } }
function addp(c, src) { if (c != "" && !(c in ps)) { ps[c] = 1; P[++np] = c; PS[np] = src } }
function gen(lang, unit, name, kind, v10, notes,   member, n, parts, np2, leaf, parent, u, ua, nu, ulast, ufull, i, lk, pk2, sl, spar, isc, k, a, w, nw) {
    nq = 0; np = 0; delete qs; delete ps; delete Q; delete P; delete QS; delete PS
    n = name
    gsub(/<init>/, "new", n)
    sub(/^(struct|union|enum|class) +/, "", n)
    sub(/^std::/, "", n)
    gsub(/<[^>]*>/, "", n); sub(/\(.*$/, "", n); sub(/ .*$/, "", n)
    if (n == "") return
    np2 = split(n, parts, /[.]|::/)
    leaf = parts[np2]
    u = unit; if (lang == "c" || lang == "cpp") { sub(/[.]h(pp)?$/, "", u); sub(/^bits\//, "", u) }
    sub(/^std(::|[.]|\/)/, "", u)
    nu = split(u, ua, /[.\/]|::/); ulast = ua[nu]
    ufull = ""; for (i = 1; i <= nu; i++) ufull = ufull (i > 1 ? "_" : "") snake(ua[i])
    parent = (np2 >= 2) ? parts[np2 - 1] : ulast
    isc = (kind == "constant" || kind == "macro" || kind == "enumerator" || kind == "variable")
    # doc mapping tables
    uk = u; gsub(/::|\//, ".", uk)
    k = lang SUBSEP uk "." n
    if (k in dmv) { nw = split(dmv[k], w, " "); for (i = 1; i <= nw; i++) addq(w[i], "doc"); docst = dms[k] }
    k = lang SUBSEP parent "." leaf
    if ((k in dmv) && (np2 >= 2 || 1)) { nw = split(dmv[k], w, " "); for (i = 1; i <= nw; i++) addq(w[i], "doc"); if (docst == "") docst = dms[k] }
    # qualified forms
    sl = snake(leaf); spar = snake(parent)
    if (lang == "c" || lang == "cpp") { addq("c_" sl); if (isc) addq("C_" leaf) }
    if (np2 >= 2 || (kind != "class" && kind != "struct" && kind != "type" && kind != "typedef" && kind != "interface" && kind != "trait" && kind != "enum" && kind != "namespace")) {
        if (spar != "" && sl != "") addq(spar "_" sl)
        if (ufull != "" && sl != "" && ufull != spar) addq(ufull "_" sl)
        if (isc) { addq(toupper(spar "_" sl)); addq(toupper(ufull "_" sl)) }
    }
    # plain forms (searched only in the hint modules; never for members of a class, whose bare names such as get, len, insert are ambiguous)
    member = (np2 >= 2 || kind == "method" || kind == "property" || ulast ~ /^[A-Z]/)
    if (!member) { addp(leaf); addp(sl); if (isc) addp(toupper(sl)) }
    if (isc && length(leaf) < 5) { np = 0; delete ps; delete P; delete PS }
    if (v10 != "") { if (lang == "python") addq(v10, "doc"); else if (!member) addp(v10, "doc") }
    k = lang SUBSEP n
    if ((k in dmv) && !member) { nw = split(dmv[k], w, " "); for (i = 1; i <= nw; i++) addp(w[i], "doc"); if (docst == "") docst = dms[k] }
    k = lang SUBSEP leaf
    if ((k in dmv) && !member) { nw = split(dmv[k], w, " "); for (i = 1; i <= nw; i++) addp(w[i], "doc"); if (docst == "") docst = dms[k] }
}
function inmods(m, hint, um) { return (m == hint) || (um != "" && m == um) }
function find_def(hint, um,   i, c, nm2, mods, nmm, j, pick, pp) {
    fd_found = 0
    for (i = 1; i <= nq + np && !fd_found; i++) {
        c = (i <= nq) ? Q[i] : P[i - nq]
        if (hint != "" && (hint SUBSEP c) in pk) { fd_mod = hint; fd_name = c; fd_found = 1; fd_qual = (i <= nq); fd_src = (i <= nq) ? QS[i] : PS[i - nq]; break }
        if (um != "" && (um SUBSEP c) in pk) { fd_mod = um; fd_name = c; fd_found = 1; fd_qual = (i <= nq); fd_src = (i <= nq) ? QS[i] : PS[i - nq]; break }
        if (hint != "" && (hint in mpfx) && ((hint SUBSEP mpfx[hint] "_" c) in pk)) { fd_mod = hint; fd_name = mpfx[hint] "_" c; fd_found = 1; fd_qual = (i <= nq); fd_src = "gen"; break }
        if (um != "" && (um in mpfx) && ((um SUBSEP mpfx[um] "_" c) in pk)) { fd_mod = um; fd_name = mpfx[um] "_" c; fd_found = 1; fd_qual = (i <= nq); fd_src = "gen"; break }
        if (i <= nq && (c in bn)) { nmm = split(bn[c], mods, " "); fd_mod = mods[1]; for (j = 1; j <= nmm; j++) if (mods[j] == hint || mods[j] == um) { fd_mod = mods[j]; break }; fd_name = c; fd_found = 1; fd_qual = 1; fd_amb = nmm; fd_src = QS[i]; break }
    }
    if (fd_found) { split(pk[fd_mod SUBSEP fd_name], pp, "\t"); fd_kind = pp[1]; fd_part = pp[2]; fd_stub = pp[3]; fd_exp = pp[4] }
}
function find_gap(hint, um, hm, leaf,   i, c, m2) {
    fg_found = 0
    for (i = 1; i <= nq + np && !fg_found; i++) {
        c = (i <= nq) ? Q[i] : P[i - nq]
        if (hint != "" && (hint SUBSEP c) in gs) { fg_mod = hint; fg_key = c; fg_found = 1; break }
        if (um != "" && (um SUBSEP c) in gs) { fg_mod = um; fg_key = c; fg_found = 1; break }
        if (hm != "" && (hm SUBSEP c) in gs) { fg_mod = hm; fg_key = c; fg_found = 1; break }
        if (i <= nq && (c in gg)) { fg_mod = gm[c]; fg_key = c; fg_found = 1; fg_glob = 1; break }
    }
    if (fg_found) { fg_stat = gs[fg_mod SUBSEP fg_key]; fg_why = gr[fg_mod SUBSEP fg_key]; if (fg_glob) { fg_stat = gg[fg_key]; fg_why = grr[fg_key] } }
}
function find_test(mod, nm,   top, k) {
    top = mod; sub(/^.*\//, "", top)
    k = nm SUBSEP top; if (k in tt) return tt[k]
    k = nm SUBSEP "*"; if (k in tt) return tt[k]
    return ""
}
function clean_notes(s,   n, a, i, r) {
    n = split(s, a, "; "); r = ""
    for (i = 1; i <= n; i++) {
        if (a[i] ~ /^(vstat|vhint|vwhy|vname)=/) continue
        r = r (r == "" ? "" : "; ") a[i]
    }
    return r
}
function row_decide(lang, unit, name, kind, area, hint, notes, v10, um,   ev, st, mod, nm2, tst, why, k, fdq) {
    fd_amb = 1; fg_glob = 0; docst = ""
    gen(lang, unit, name, kind, v10, notes)
    find_def(hint, um)
    r_stat = "unmapped"; r_mod = ""; r_name = ""; r_test = ""; r_ev = ""; r_why = ""
    if (pass == 1) return
    find_gap(hint, um, fd_found ? fd_mod : "")
    if (fd_found) {
        r_mod = fd_mod; r_name = fd_name
        if (fd_stub == 1 || (fg_found && fg_stat == "stub")) { r_stat = "stub"; r_ev = "export-stub" ; if (fg_found && fg_stat == "stub") r_why = fg_why }
        else {
            r_test = find_test(fd_mod, fd_name)
            if (r_test != "") { r_stat = "built"; r_ev = "export-test" } else { r_stat = "subset"; r_ev = "export-no-test" }
            if (fd_exp == 0) { r_stat = "subset"; r_ev = (r_test != "") ? "defined-not-exported-test" : "defined-not-exported-no-test" }
            if (fd_src == "doc" && lang != "python" && r_stat == "built") { r_stat = "subset"; r_ev = "export-via-doc-table" }
            if (fg_found && fg_stat == "subset" && r_stat == "built") { r_stat = "subset"; r_ev = "export-test-gaps-subset"; r_why = fg_why }
        }
        if (fd_amb > 1) r_ev = r_ev ",amb=" fd_amb
    } else if (fg_found && (fg_stat == "stub" || fg_stat == "blocked" || fg_stat == "oos")) {
        r_stat = (fg_stat == "oos") ? "out_of_scope" : fg_stat; r_mod = fg_mod; r_name = fg_key; r_ev = "gaps-" fg_stat; r_why = fg_why
    } else if (docst != "") {
        r_stat = docst; r_ev = "doc-" docst; r_why = "doc mapping table"
    } else {
        for (k = 1; k <= no; k++) {
            if (ol[k] != "*" && ol[k] != lang) continue
            if (unit !~ ou[k] || name !~ on[k] || area !~ oa[k] || notes !~ oz[k]) continue
            r_stat = "out_of_scope"; r_ev = "rule-oos:" or_[k]; break
        }
    }
}
FNR == 1 {
    fileno++
    if (fileno == 2) {
        pass = 2
        for (vk in vlist) {
            nv = split(vlist[vk], vm, " "); best = ""; bc = 0
            for (j = 1; j <= nv; j++) { c = vote[vk SUBSEP vm[j]]; if (c > bc || (c == bc && vm[j] < best)) { best = vm[j]; bc = c } }
            unitmod[vk] = best
        }
        print
    }
    next
}
{
    hint = $9; vh = 0
    if (match($13, /(^|; )vhint=[^;]*/)) { hint = substr($13, RSTART, RLENGTH); sub(/^.*vhint=/, "", hint); if (hint == "-") hint = ""; vh = 1 }
    notes = clean_notes($13)
    v10 = $10
    if (match($13, /(^|; )vname=[^;]*/)) { v10 = substr($13, RSTART, RLENGTH); sub(/^.*vname=/, "", v10); if (v10 == "-") v10 = "" }
    vk = $2 SUBSEP $3
    if (pass == 1) {
        row_decide($2, $3, $4, $5, $8, hint, $13, v10, "")
        if (fd_found && fd_qual) { vote[vk SUBSEP fd_mod]++; if (!((vk SUBSEP fd_mod) in seenv)) { seenv[vk SUBSEP fd_mod] = 1; vlist[vk] = vlist[vk] " " fd_mod } }
        next
    }
    row_decide($2, $3, $4, $5, $8, hint, $13, v10, (vk in unitmod) ? unitmod[vk] : "")
    if (r_mod != "") { newmod = r_mod } else newmod = hint
    nm = (r_name != "") ? r_name : v10
    out_notes = notes
    if (r_ev != "") out_notes = out_notes (out_notes == "" ? "" : "; ") "vstat=" r_ev
    if (r_why != "" && r_stat != "built") { gsub(/[\t;|]/, ",", r_why); out_notes = out_notes "; vwhy=" r_why }
    if (nm != v10) out_notes = out_notes (out_notes == "" ? "" : "; ") "vname=" (v10 == "" ? "-" : v10)
    if (newmod != hint) out_notes = out_notes "; vhint=" (hint == "" ? "-" : hint)
    $9 = newmod; $10 = nm; $11 = r_stat; $12 = r_test; $13 = out_notes
    print
}
