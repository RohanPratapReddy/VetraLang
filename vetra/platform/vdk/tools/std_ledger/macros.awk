# macros.awk : macros of a "-dD -E" preprocessor listing as raw ledger rows (POSIX awk).
# Usage: cc -dD -E TU | awk -v cxx=0|1 [-v hdrs=FILE] [-v wrapper=NAME] [-v keep=REGEX_FOR_FILES] -f macros.awk
# A macro belongs to the header that defines it (C: a listed header or else wrapper; C++: the defining file below the C++ header directory).
# Output: unit TAB name TAB kind TAB signature TAB arity TAB notes. Macros that start with an underscore are not emitted, except the
# standard-mandated names matching ^__(cpp_|cplusplus|STDC_|bool_true_false_are_defined|alignas_is_defined|alignof_is_defined).
function norm(p,   q) {
    q = p
    gsub(/\/usr\/lib\/gcc\/[^\/]+\/[0-9]+\/\.\.\/\.\.\/\.\.\/\.\.\//, "/usr/", q)
    if (sub(/^.*\/c\+\+\/[0-9]+\//, "", q)) return q
    if (sub(/^.*\/include\/x86_64-linux-gnu\//, "", q)) return q
    sub(/^.*\/include\//, "", q)
    return q
}
BEGIN {
    if (hdrs != "") while ((getline l < hdrs) > 0) { split(l, hf, "\t"); ho[hf[1]] = hf[2] }
    if (owners != "") while ((getline l < owners) > 0) { if (l ~ /^#/ || l == "") continue; split(l, of, "\t"); opat[++nown] = of[1]; ohdr[nown] = of[2] }
    cur = "<built-in>"
}
/^# [0-9]+ "/ { s = $0; sub(/^# [0-9]+ "/, "", s); sub(/".*$/, "", s); cur = s; next }
/^#undef / { n = $2; delete body[n]; delete file[n]; next }
/^#define / {
    s = substr($0, 9)
    match(s, /^[A-Za-z_][A-Za-z0-9_]*/)
    n = substr(s, 1, RLENGTH); r = substr(s, RLENGTH + 1)
    if (!(n in body)) order[++cnt] = n
    if (substr(r, 1, 1) == "(") { i = index(r, ")"); args[n] = substr(r, 2, i - 2); r = substr(r, i + 1); fn[n] = 1 } else { fn[n] = 0; args[n] = "" }
    sub(/^ /, "", r)
    body[n] = r; file[n] = cur
}
END {
    for (i = 1; i <= cnt; i++) {
        n = order[i]
        if (!(n in body)) continue
        if (n ~ /^_/ && n !~ /^__(cpp_|cplusplus|STDC_|bool_true_false_are_defined|alignas_is_defined|alignof_is_defined)/) continue
        f = file[n]
        if (f == "<built-in>" || f == "<command-line>") {
            if (n !~ /^(__cpp_|__cplusplus|__STDC_|__STDC__|__bool_true|__alignas_is|__alignof_is)/) continue
            u = "predefined"
        } else {
            u = norm(f)
            if (cxx) { if (f !~ /\/c\+\+\//) continue }
            else if (!(u in ho)) { w = wrapper; for (j = 1; j <= nown; j++) if (u ~ opat[j]) { w = ohdr[j]; break }; u = w }
        }
        b = body[n]
        gsub(/[\t\r\n]/, " ", b)
        if (fn[n]) {
            na = (args[n] == "") ? 0 : split(args[n], aa, ",")
            printf "%s\t%s\tmacro\t%s(%s) %s\t%d\t%s\n", u, n, n, args[n], b, na, (!cxx && (u in ho) ? "origin=" ho[u] : "")
        } else {
            k = (b ~ /^[-+~(]*[0-9'"]/ || b ~ /^\([a-z_ ]+\)[-+~(]*[0-9]/ || b ~ /^[A-Z][A-Z0-9_]*$/) ? "constant" : "macro"
            printf "%s\t%s\t%s\t%s %s\t\t%s\n", u, n, k, n, b, (!cxx && (u in ho) ? "origin=" ho[u] : "")
        }
    }
}
