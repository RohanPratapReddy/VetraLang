# ast_decls.awk : declarations of a clang text AST dump (clang -Xclang -ast-dump) as raw ledger rows (POSIX awk).
# Usage: clang ... -fsyntax-only -Xclang -ast-dump TU | awk -v cxx=0|1 [-v hdrs=FILE] [-v wrapper=NAME] -f ast_decls.awk
#   cxx=1   C++ mode: only entities of namespace std (and the global operator new and delete), qualified names with "::", public members only
#   hdrs    (C mode) file of "<header><TAB><origin>" lines: a declaration whose declaring file is a listed header belongs to that header,
#           every other declaration (internal include files) belongs to wrapper, the header whose translation unit was dumped
# Output, one line per entity: unit TAB name TAB kind TAB signature TAB arity TAB notes   (unsorted, may contain duplicates)
# Names that start with an underscore (at any scope level) are implementation names and are not emitted.
function norm(p,   q) {
    q = p
    gsub(/\/usr\/lib\/gcc\/[^\/]+\/[0-9]+\/\.\.\/\.\.\/\.\.\/\.\.\//, "/usr/", q)
    if (sub(/^.*\/c\+\+\/[0-9]+\//, "", q)) return q
    if (sub(/^.*\/include\/x86_64-linux-gnu\//, "", q)) return q
    sub(/^.*\/include\//, "", q)
    return q
}
function unit_of(   f, i) {
    f = norm(pf)
    if (cxx) return f
    if (f in ho) return f
    for (i = 1; i <= nown; i++) if (f ~ opat[i]) return ohdr[i]
    return wrapper
}
function origin_of(u) { return (u in ho) ? ho[u] : "glibc" }
function validname(n) { return n ~ /^(~?[A-Za-z_][A-Za-z0-9_]*|operator.*)$/ }
function badname(q,   n, i, a) {
    n = split(q, a, /::|\./)
    for (i = 1; i <= n; i++) if (a[i] ~ /^~?_/) return 1
    return 0
}
function inanon(d,   i) { for (i = 1; i < d; i++) if (sc[i] == "\001anon") return 1; return 0 }
function qual(d, base,   i, r) {
    r = ""
    for (i = 1; i < d; i++) if (sc[i] != "" && sc[i] != "\001anon") r = (r == "" ? sc[i] : r SEP sc[i])
    return (r == "" ? base : r SEP base)
}
function ismod(t) { return (t ~ /^(used|referenced|constexpr|consteval|constinit|static|virtual|inline|extern|implicit-inline|pure|default|delete|hidden|invalid|unused|mutable|final|noexcept|trivial|cinit|callinit|listinit|thread_local|explicit|friend|imported|definition)$/) }
function pv(d) {
    if (!vis[d-1]) return 0
    if (ctx[d-1] ~ /^(CXXRecordDecl|RecordDecl)$/) return (acc[d-1] == "public")
    return 1
}
function parse_hdr(   h, e) {
    h = hdr
    sub(/^[A-Za-z_]+ 0x[0-9a-f]+ /, "", h)
    gsub(/(prev|parent) 0x[0-9a-f]+ /, "", h)
    e = index(h, "> ")
    if (e) h = substr(h, e + 2); else { e = index(h, ">"); if (e) h = substr(h, e + 1) }
    NT = split(h, TK, " ")
    if (NT >= 1 && TK[1] ~ /^([^ ]*:[0-9]+:[0-9]+)$/) { for (e = 1; e < NT; e++) TK[e] = TK[e+1]; NT-- }
}
function lastname(   i) {
    for (i = NT; i >= 1; i--) if (!ismod(TK[i])) return TK[i]
    return ""
}
function funcname(   i, r) {
    for (i = 1; i <= NT; i++) if (TK[i] == "operator" || TK[i] ~ /^operator[^A-Za-z0-9_]/) {
        r = TK[i]; for (i++; i <= NT; i++) r = r " " TK[i]
        return r
    }
    return lastname()
}
function sigdecl(n, t, noret,   p, ret) {
    p = index(t, "(")
    if (p == 0) return n " " t
    if (substr(t, p + 1, 1) == "*") return n " :: " t
    ret = substr(t, 1, p - 1); sub(/ +$/, "", ret)
    if (noret || ret == "") return n substr(t, p)
    return ret " " n substr(t, p)
}
function flags(   f) {
    f = ""
    if (index(" " node " ", " static ")) f = f " static"
    if (index(" " node " ", " virtual ")) f = f " virtual"
    if (index(" " node " ", " constexpr ")) f = f " constexpr"
    if (index(" " node " ", " consteval ")) f = f " consteval"
    if (index(" " node " ", " pure ")) f = f " pure"
    if (index(" " node " ", " delete ")) f = f " deleted"
    if (index(" " node " ", " default ")) f = f " defaulted"
    sub(/^ /, "", f); gsub(/ /, ",", f)
    return f
}
function emit(u, n, k, s, a, no,   o) {
    if (badname(n)) return
    if (cxx && n !~ /^std::/ && n !~ /^operator (new|delete)/) return
    gsub(/[\t\r\n]/, " ", s)
    o = origin_of(u)
    if (!cxx && o != "") no = (no == "" ? "origin=" o : "origin=" o ";" no)
    print u "\t" n "\t" k "\t" s "\t" a "\t" no
}
function setpend(u, n, k, s, no) { pend = 1; pd = D; pu = u; pn = n; pk = k; ps = s; pno = no; parn = 0; pval = "" }
function flushp(   s) {
    if (!pend) return
    pend = 0
    if (pk == "using") pk = "type"
    s = ps
    if (pk == "enumerator" && pval != "") s = ps " = " pval
    emit(pu, pn, pk, s, (pk == "function" || pk == "method" || pk == "operator") ? parn : "", pno)
}
function tpar_add(   n, t) {
    n = TK[NT]
    if (n ~ /^[0-9]+$/ || n ~ /^0x/) n = ""
    if (kind == "TemplateTypeParmDecl") t = "typename" (n != "" ? " " n : "")
    else if (kind == "NonTypeTemplateParmDecl") { match(node, /'[^']*'/); t = substr(node, RSTART + 1, RLENGTH - 2) (n != "" ? " " n : "") }
    else t = "template" (n != "" ? " " n : "")
    tpar[D-1] = (tpar[D-1] == "" ? t : tpar[D-1] ", " t)
}
function tprefix() { return (ctx[D-1] ~ /Template/ && tpar[D-1] != "") ? "template<" tpar[D-1] "> " : (ctx[D-1] ~ /Template/ ? "template<> " : "") }
BEGIN {
    SEP = cxx ? "::" : "."
    if (hdrs != "") while ((getline l < hdrs) > 0) { split(l, hf, "\t"); ho[hf[1]] = hf[2] }
    if (owners != "") while ((getline l < owners) > 0) { if (l ~ /^#/ || l == "") continue; split(l, of, "\t"); opat[++nown] = of[1]; ohdr[nown] = of[2] }
    vis[0] = 1; ctx[0] = "TU"; cur = ""
}
{
    line = $0
    if (!match(line, /[|`]-/)) next
    D = (RSTART + 1) / 2
    node = substr(line, RSTART + 2)
    if (pend && D <= pd) flushp()
    kind = node; sub(/[ ].*$/, "", kind)
    q = index(node, "'")
    hdr = q ? substr(node, 1, q - 1) : node
    ee = index(hdr, "> "); rng = ee ? substr(hdr, 1, ee) : hdr; rst = ee ? substr(hdr, ee + 2) : ""
    s = rng; bf = cur; nt = 0
    while (match(s, /[^ <>,]+:[0-9]+:[0-9]+/)) {
        t = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH); nt++
        if (t !~ /^(line|col):/) { sub(/:[0-9]+:[0-9]+$/, "", t); cur = t; if (nt == 1) bf = t }
    }
    pf = bf
    if (match(rst, /^[^ ]+:[0-9]+:[0-9]+/)) {
        t = substr(rst, 1, RLENGTH)
        if (t ~ /^(line|col):/) pf = cur
        else { sub(/:[0-9]+:[0-9]+$/, "", t); cur = t; pf = t }
    }
    if (D == 1 && kind != "TypedefDecl" && kind !~ /Record/) anon = 0
    vis[D] = 0; sc[D] = ""; ctx[D] = kind
    if (kind == "ParmVarDecl") { if (pend && D == pd + 1) parn++; next }
    if (pend && (kind == "UsingShadowDecl") && pk == "using" && D == pd + 1 && !upk) {
        parse_hdr()
        for (i = 1; i <= NT; i++) if (TK[i] ~ /^0x/) { w = TK[i-1]; break }
        pk = (w ~ /Function/) ? "function" : (w ~ /Var/) ? "variable" : (w ~ /Typedef|TypeAlias/) ? "typedef" : (w ~ /CXXRecord/) ? "class" : (w ~ /Record/) ? "struct" : (w ~ /Enum/) ? "enum" : "type"
        upk = 1
        next
    }
    if (pend && pk == "enumerator" && D > pd && pval == "" && match(node, /value: U?Int -?[0-9]+/)) { pval = substr(node, RSTART, RLENGTH); sub(/^value: U?Int /, "", pval); next }
    if (kind == "TemplateTypeParmDecl" || kind == "NonTypeTemplateParmDecl" || kind == "TemplateTemplateParmDecl") {
        if (ctx[D-1] ~ /Template/) { parse_hdr(); tpar_add() }
        next
    }
    if (index(hdr, "<<invalid sloc>>") || index(" " hdr " ", " implicit ")) next
    if (kind == "NamespaceDecl") {
        if (cxx == 0) next
        parse_hdr(); n = ""; inl = 0
        for (i = 1; i <= NT; i++) { if (TK[i] == "inline") inl = 1; else if (!ismod(TK[i]) && n == "") n = TK[i] }
        if (n == "") next
        if (D == 1 && n != "std") next
        if (n ~ /^_/) { if (inl) { vis[D] = vis[D-1] } ; next }
        vis[D] = vis[D-1]; sc[D] = n
        next
    }
    if (kind == "LinkageSpecDecl") { vis[D] = vis[D-1]; next }
    if (kind == "AccessSpecDecl") { parse_hdr(); acc[D-1] = TK[NT]; next }
    if (kind ~ /^(ClassTemplateDecl|FunctionTemplateDecl|VarTemplateDecl|TypeAliasTemplateDecl)$/) { vis[D] = pv(D); tpar[D] = ""; next }
    if (kind == "ConceptDecl") {
        if (!pv(D)) next
        parse_hdr(); n = lastname()
        if (validname(n)) emit(unit_of(), qual(D, n), "template", "concept " n, "", "concept")
        next
    }
    if (kind == "CXXRecordDecl" || kind == "RecordDecl") {
        if (!pv(D)) next
        if (!index(" " hdr " ", " definition ")) next
        parse_hdr(); kw = ""; n = ""
        for (i = 1; i <= NT; i++) { if (TK[i] ~ /^(struct|class|union)$/) { kw = TK[i]; n = (i < NT && TK[i+1] != "definition") ? TK[i+1] : ""; break } }
        if (kw == "") next
        acc[D] = (kw == "class") ? "private" : "public"
        if (n == "" || !validname(n)) {
            if (ctx[D-1] ~ /^(CXXRecordDecl|RecordDecl)$/) { vis[D] = 1 } else { anon = 2; anonf = ""; vis[D] = 1; sc[D] = "\001anon" }
            next
        }
        nm = cxx ? n : (kw " " n)
        sc[D] = nm; vis[D] = 1
        k = (kw == "class") ? "class" : "struct"
        emit(unit_of(), qual(D, nm), k, tprefix() kw " " n, "", (kw == "union" ? "union" : ""))
        next
    }
    if (kind == "FieldDecl") {
        if (!pv(D)) next
        parse_hdr(); n = lastname()
        if (!validname(n)) next
        if (inanon(D)) { anonf = anonf n "\001" qt_of() "\002"; next }
        emit(unit_of(), qual(D, n), "variable", qt_of() " " n, "", "field")
        next
    }
    if (kind == "EnumDecl") {
        if (!pv(D)) next
        parse_hdr(); n = ""; scoped = 0
        for (i = 1; i <= NT; i++) { if (TK[i] ~ /^(class|struct)$/) scoped = 1; else if (!ismod(TK[i])) n = TK[i] }
        vis[D] = 1
        if (n != "" && validname(n)) {
            nm = cxx ? n : "enum " n
            if (scoped) sc[D] = nm
            emit(unit_of(), qual(D, nm), "enum", "enum " (scoped ? "class " : "") n, "", scoped ? "scoped" : "")
            if (cxx && !scoped) sc[D] = ""
        }
        next
    }
    if (kind == "EnumConstantDecl") {
        if (ctx[D-1] != "EnumDecl" || !vis[D-1]) next
        parse_hdr(); n = lastname()
        if (!validname(n)) next
        setpend(unit_of(), qual(D, n), "enumerator", n, "")
        next
    }
    if (kind == "TypedefDecl" || kind == "TypeAliasDecl") {
        if (!pv(D)) next
        parse_hdr(); n = lastname()
        if (!validname(n)) next
        t = qt_of()
        u = unit_of()
        if (!cxx && anon == 2) {
            emit(u, n, "struct", "struct " n, "", "anonymous_typedef")
            m = split(anonf, fl, "\002")
            for (i = 1; i < m; i++) { split(fl[i], fp, "\001"); emit(u, n "." fp[1], "variable", fp[2] " " fp[1], "", "field") }
        }
        anon = 0
        if (kind == "TypeAliasDecl") emit(u, qual(D, n), "type", tprefix() "using " n " = " t, "", "")
        else emit(u, qual(D, n), "typedef", "typedef " t " " n, "", "")
        next
    }
    if (kind == "VarDecl") {
        if (!pv(D)) next
        parse_hdr(); n = lastname()
        if (!validname(n)) next
        t = qt_of()
        k = (t ~ /^const / || index(" " node " ", " constexpr ")) ? "constant" : "variable"
        emit(unit_of(), qual(D, n), k, tprefix() t " " n, "", flags())
        next
    }
    if (kind == "UsingDecl") {
        if (!cxx || !pv(D)) next
        parse_hdr(); n = TK[NT]; sub(/^.*::/, "", n)
        if (!validname(n)) next
        upk = 0
        setpend(unit_of(), qual(D, n), "using", "using " TK[NT], "using")
        next
    }
    if (kind ~ /^(FunctionDecl|CXXMethodDecl|CXXConstructorDecl|CXXDestructorDecl|CXXConversionDecl)$/) {
        if (!pv(D)) next
        if (index(node, " implicit_instantiation") || index(node, "instantiated_from") || index(node, "explicit_instantiation") || index(node, "explicit_specialization")) next
        parse_hdr(); n = funcname()
        if (!validname(n)) next
        t = qt_of()
        isop = (n ~ /^operator/)
        isstatic = index(" " hdr " ", " static ")
        k = isop ? "operator" : ((kind ~ /Method|Constructor|Destructor|Conversion/ && !isstatic) ? "method" : "function")
        nm = (isop || n ~ /^~/ || kind == "CXXConstructorDecl") ? 1 : 0
        no = flags(); if (tprefix() != "") no = (no == "" ? "template" : no ",template")
        setpend(unit_of(), qual(D, n), k, tprefix() sigdecl(n, t, kind == "CXXConstructorDecl" || kind == "CXXDestructorDecl"), no)
        next
    }
    if (kind == "RecordType" || kind == "Record") next
}
function qt_of(   x) {
    if (match(node, /'[^']*'/)) return substr(node, RSTART + 1, RLENGTH - 2)
    return ""
}
END { flushp() }
