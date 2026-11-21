# assemble_index.awk : the index builder's second step. Input: the R lines of extract_forms.awk (tab separated) followed by the h, x and d lines of build_main (space separated); the variable out is the
# prefix of the three scratch files written (out.h, out.p, out.d: unsorted H, sorted-by-input P and D lines, the shell sorts them) and the statistics go to standard error.
BEGIN { FS = "[ \t]"; ph = out ".h"; pp = out ".p"; pd = out ".d" }
$1 == "R" { pid = sprintf("%05d", $2); rm[pid] = $6; rdom[pid] = $3; rkind[pid] = $4; rpk[pid] = $5; rder[pid] = $7; order[++nr] = pid; next }
$1 == "d" { dok[$2] = ($3 == 0); next }
$1 == "x" { nskip++; skip[$4]++; next }
$1 == "h" {
    pid = $2; form = $3 + 0; key = $4 " " $5 " " $6 " " pid
    if (!((key SUBSEP form) in fs)) { fs[key SUBSEP form] = 1; mask[key] += 2 ^ form }
    nform++
    if (!((pid SUBSEP $4) in seen)) { seen[pid SUBSEP $4] = 1; ph7[pid] = ph7[pid] " " $4; nh7[pid]++ }
    fm[pid]++
    if (!($4 in hp)) { hp[$4] = pid; hn[$4] = 1; ndistinct++ } else if (!(($4 SUBSEP pid) in hseen)) { hn[$4]++ }
    hseen[$4 SUBSEP pid] = 1
    next
}
END {
    for (key in mask) { printf "H %s %04x\n", key, mask[key] > ph; npair++ }
    for (i = 1; i <= nr; i++) {
        pid = order[i]
        n = split(substr(ph7[pid], 2), arr, " ")
        for (a = 2; a <= n; a++) { v = arr[a]; b = a - 1; while (b >= 1 && arr[b] > v) { arr[b + 1] = arr[b]; b-- } arr[b + 1] = v }
        line = ""
        for (a = 1; a <= n; a++) line = line " " arr[a]
        printf "P %s %s %s %s %s %d %d%s\n", pid, rm[pid], rdom[pid], rkind[pid], rpk[pid], fm[pid] + 0, n, line > pp
        if (rder[pid] != "-" && dok[pid]) { printf "D %s %s %s\n", pid, rm[pid], rder[pid] > pd; nder++; if (!(rder[pid] in dh)) { dh[rder[pid]] = 1; ndh++ } }
        np++
    }
    shared = 0; maxp = 0
    for (h in hn) { if (hn[h] > 1) { shared++; if (hn[h] > maxp) maxp = hn[h] } }
    printf "rows=%d forms_hashed=%d forms_skipped=%d distinct_hashes=%d hash_pid_pairs=%d hashes_shared_by_several_pids=%d max_pids_per_hash=%d derivative_modules=%d derivative_distinct=%d\n", np, nform, nskip + 0, ndistinct, npair, shared, maxp, nder + 0, ndh + 0 > "/dev/stderr"
    printf "COUNTS %d %d %d\n", npair, np, nder + 0
    close(ph); close(pp); close(pd)
}
