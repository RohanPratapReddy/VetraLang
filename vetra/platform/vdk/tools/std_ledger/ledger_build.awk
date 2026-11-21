# ledger_build.awk : shared core of the ledger builders (POSIX awk).
# Variables: LANG (language key), RULES (area rules table file), EXISTING (existing ledger file or empty).
# Input: raw rows "unit<TAB>name<TAB>kind<TAB>signature<TAB>arity<TAB>notes" (stdin or files after the vocabulary files).
# Output: the complete ledger (header, the existing rows in their order, then rows with new ids appended).
BEGIN {
    nl = 0
    if (LIBRULES != "") { while ((getline line < LIBRULES) > 0) { if (line ~ /^#/ || line == "") continue; split(line, lf, "\t"); nl++; lre[nl] = lf[1]; lar[nl] = lf[2] } close(LIBRULES) }
    FS = "\t"; OFS = "\t"
    nk = split("function method class struct type typedef enum enumerator constant variable macro template operator trait namespace intrinsic iterator algorithm container property decorator exception interface header abi_rule syscall asm_sequence", ka, " ")
    for (i = 1; i <= nk; i++) KIND[ka[i]] = 1
    KMAP["const"] = "constant"; KMAP["var"] = "variable"; KMAP["module"] = "namespace"; KMAP["package"] = "namespace"; KMAP["library"] = "namespace"
    nr = 0
    while ((getline line < RULES) > 0) {
        if (line ~ /^#/ || line == "") continue
        split(line, f, "\t")
        if (f[1] != LANG && f[1] != "*") continue
        nr++; rl[nr] = f[2]; rn[nr] = f[3]; ra[nr] = f[4]
    }
    close(RULES)
    HEADER = "id\tlanguage\tunit\tname\tkind\tsignature\tarity\tarea\tvetra_module\tvetra_name\tstatus\ttest\tnotes"
    print HEADER
    if (EXISTING != "") {
        first = 1
        while ((getline line < EXISTING) > 0) {
            if (first) { first = 0; continue }
            split(line, g, "\t")
            if (g[1] in have) continue
            have[g[1]] = 1; print line
            b = g[1]; sub(/#[0-9]+$/, "", b); if (!(b in cnt)) cnt[b] = 0
            if (match(g[1], /#[0-9]+$/)) { k = substr(g[1], RSTART + 1) + 0; if (k > cnt[b]) cnt[b] = k } else if (cnt[b] < 1) cnt[b] = 1
            sk[b SUBSEP g[5] SUBSEP g[6]] = g[1]
        }
        close(EXISTING)
    }
}
function area(unit, name, nt,   i, r, ln) {
    if (nl > 0 && nt ~ /library=|library-knowledge|owner-document/) {
        ln = unit; if (match(nt, /library=[^;]+/)) ln = substr(nt, RSTART + 8, RLENGTH - 8)
        for (i = 1; i <= nl; i++) if (ln ~ lre[i]) return lar[i]
    }
    r = area1(unit, name)
    if (r == "other" && unit == "globalThis") r = area1(name, "")
    return r
}
function area1(unit, name,   i) {
    for (i = 1; i <= nr; i++) {
        if ((rl[i] == "" || unit ~ rl[i]) && (rn[i] == "" || name ~ rn[i])) return ra[i]
    }
    return "other"
}
function clean(s) { gsub(/[\t\r\n]+/, " ", s); return s }
NF >= 3 {
    unit = clean($1); name = clean($2); kind = $3
    if (kind in KMAP) kind = KMAP[kind]
    if (!(kind in KIND)) { printf "ledger_build: unknown kind %s for %s %s\n", kind, unit, name > "/dev/stderr"; bad = 1; next }
    sig = clean($4); ar = $5; nt = clean($6)
    base = LANG ":" unit ":" name
    key = base SUBSEP kind SUBSEP sig
    if (key in sk) next
    if (!(base in cnt)) cnt[base] = 0
    cnt[base]++
    id = (cnt[base] == 1) ? base : base "#" cnt[base]
    if (id in have) next
    have[id] = 1; sk[key] = id
    print id, LANG, unit, name, kind, sig, ar, area(unit, name, nt), "", "", "unmapped", "", nt
}
END { if (bad) exit 3 }
