# rename_shared_names.awk: gives every name that the second unit shares with the first the prefix native_. Strings and comments stay as they are.
# usage: awk -f rename.awk other_unit.vtra unit.vtra unit.vtra  (the unit is read twice: its definitions, then its text)
function defined(line,    w, n, p) {
    if (line !~ /^\$(fn|const|static|struct): /) return ""
    p = line; sub(/^\$(fn|const|static|struct): /, "", p)
    if (line !~ /^\$(fn|struct): /) sub(/^[A-Za-z_][A-Za-z0-9_<>]* +/, "", p)
    if (match(p, /^[A-Za-z_][A-Za-z0-9_]*/)) return substr(p, 1, RLENGTH)
    return ""
}
FNR == 1 { file++ }
file == 1 { w = defined($0); if (w != "") other[w] = 1; next }
file == 2 { w = defined($0); if (w != "" && (w in other)) shared[w] = 1; next }
{
    out = ""; rest = $0
    while (rest != "") {
        c = substr(rest, 1, 1)
        if (c == "#") { out = out rest; break }
        if (c == "\"" && match(rest, /^"([^"\\]|\\.)*"/)) { out = out substr(rest, 1, RLENGTH); rest = substr(rest, RLENGTH + 1); continue }
        if (c == "'" && match(rest, /^'([^'\\]|\\.)*'/)) { out = out substr(rest, 1, RLENGTH); rest = substr(rest, RLENGTH + 1); continue }
        if (match(rest, /^[A-Za-z_0-9]+/)) {
            w = substr(rest, 1, RLENGTH); rest = substr(rest, RLENGTH + 1)
            if (w in shared) w = "native_" w
            out = out w; continue
        }
        out = out c; rest = substr(rest, 2)
    }
    print out
}
