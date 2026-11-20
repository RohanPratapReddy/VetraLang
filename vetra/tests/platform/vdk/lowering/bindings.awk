# bindings.awk SOURCE.vtra : the side information the listing lacks (it carries no function names and no system call identities): "entry N" is the ordinal of the function named main among
# the functions in declaration order; "imp ORD NR RAW" gives for the import ordinal ORD (order in which the front end first creates the extern of a system call form, counted by the
# closing parenthesis of the call) the system call number NR and RAW (1 for the raw form whose first argument is the number).
function nr_of(n) {
    if (n == "write") return 1; if (n == "read") return 0; if (n == "open") return 2; if (n == "close") return 3
    if (n == "mmap") return 9; if (n == "exit") return 60; return 0
}
{ sub(/[ \t]#.*$/, ""); sub(/^#.*$/, ""); src = src $0 "\n" }
END {
    n = length(src); sp = 0; ord = 0; fns = 0; mainord = -1
    nf = split(src, lines, "\n")
    for (i = 1; i <= nf; i++) if (lines[i] ~ /^\$fn:"/) { name = lines[i]; sub(/^\$fn:"/, "", name); sub(/".*$/, "", name); if (name == "main") mainord = fns; fns++ }
    i = 1
    while (i <= n) {
        c = substr(src, i, 1)
        if (c == "\"") { i++; while (i <= n && substr(src, i, 1) != "\"") { if (substr(src, i, 1) == "\\") i++; i++ } i++; continue }
        if (c == "'") { i++; while (i <= n && substr(src, i, 1) != "'") { if (substr(src, i, 1) == "\\") i++; i++ } i++; continue }
        if (c == "$" && substr(src, i, 5) == "$sys_") {
            j = i + 5; nm = ""
            while (substr(src, j, 1) ~ /[a-z_]/) { nm = nm substr(src, j, 1); j++ }
            k = j; while (substr(src, k, 1) ~ /[ \t\n]/) k++
            if (substr(src, k, 1) == "(") {
                if (sp > 0 && owner[sp] != 0) saw[owner[sp]] = 1
                fr++; sp++; owner[sp] = fr; fname[fr] = nm; commas[fr] = 0; saw[fr] = 0
                i = k + 1; continue
            }
            i = j; continue
        }
        if (c == "(") { if (sp > 0 && owner[sp] != 0) saw[owner[sp]] = 1; sp++; owner[sp] = 0; i++; continue }
        if (c == ")") {
            if (sp > 0) {
                f = owner[sp]; sp--
                if (f != 0) {
                    na = saw[f] ? commas[f] + 1 : 0; key = fname[f] SUBSEP na
                    if (!(key in seen)) { seen[key] = 1; raw = (fname[f] == "call") ? 1 : 0; imp[ord] = ord " " nr_of(fname[f]) " " raw; ord++ }
                }
            }
            i++; continue
        }
        if (c == ",") { if (sp > 0 && owner[sp] != 0) commas[owner[sp]]++; i++; continue }
        if (c !~ /[ \t\n]/ && sp > 0 && owner[sp] != 0) saw[owner[sp]] = 1
        i++
    }
    print "entry " mainord
    for (o = 0; o < ord; o++) print "imp " imp[o]
}
