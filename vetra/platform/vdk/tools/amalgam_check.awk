# amalgam_check.awk : cross-part checks and the symbol budget (POSIX awk). Used by amalgam.sh.
# Input 1 (meta):  "part<TAB>name<TAB>provides-patterns (comma separated)"  one record per part, in order
# Input 2 (decls): records of decls.awk for every part, in order
# -v ceiling=N sets the symbol ceiling used for the report line
# Output: error lines "error: ..." on stdout (one per problem) and the totals line
#   "TOTALS functions=F structs=S buffers=U fields=X params=P locals=Q globals=G estimated=E"
# Counting rule: the primitive compiler never deletes a symbol, so every global, struct field, parameter and local declaration counts once.
FNR == NR {
    split($0, f, "\t")
    nparts++; pname[f[2]] = 1
    np = split(f[3], pats, ",")
    for (i = 1; i <= np; i++) { if (pats[i] != "") { npat[f[2]]++; pat[f[2], npat[f[2]]] = pats[i] } }
    next
}
{
    split($0, f, "\t")
    kind = f[1]; name = f[2]; part = f[3]; line = f[4]; extra = f[5]
    if (kind == "fn" || kind == "struct" || kind == "buf") {
        if (kind == "fn") nfn++; else if (kind == "struct") nst++; else nbuf++
        if (name in gpart) {
            printf "error: duplicate name '%s': part %s line %s and part %s line %s\n", name, gpart[name], gline[name], part, line
        } else { gpart[name] = part; gline[name] = line }
        ok = 0
        for (i = 1; i <= npat[part]; i++) {
            p = pat[part, i]
            if (p ~ /\*$/) { q = substr(p, 1, length(p) - 1); if (substr(name, 1, length(q)) == q) ok = 1 }
            else if (p == name) ok = 1
        }
        if (!ok) printf "error: name '%s' (part %s line %s) does not match the part's PROVIDES list\n", name, part, line
    } else if (kind == "field") nfield++
    else if (kind == "param") { npar++; nloc_all++; lname[nloc_all] = name; lpart[nloc_all] = part; lline[nloc_all] = line; lfn[nloc_all] = extra }
    else if (kind == "local") { nlocal++; nloc_all++; lname[nloc_all] = name; lpart[nloc_all] = part; lline[nloc_all] = line; lfn[nloc_all] = extra }
}
END {
    for (i = 1; i <= nloc_all; i++) {
        if (lname[i] in gpart)
            printf "error: local or parameter '%s' of %s (part %s line %s) has the name of the global declared in part %s line %s\n", lname[i], lfn[i], lpart[i], lline[i], gpart[lname[i]], gline[lname[i]]
    }
    g = nfn + nst + nbuf
    printf "TOTALS functions=%d structs=%d buffers=%d fields=%d params=%d locals=%d globals=%d estimated=%d\n", nfn, nst, nbuf, nfield, npar, nlocal, g, g + nfield + npar + nlocal
}
