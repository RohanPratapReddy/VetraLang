# status_docmap.awk : source name -> Vetra name tables of the std documents (POSIX awk). Input: the markdown files of docs/std (paths relative to DOCS).
# A table whose header cell 1 names a language (Python, Java, Rust, Go, C, C++, JavaScript, TypeScript, Fortran) and whose later header cell 2 names Vetra maps
# its rows: cell 1 first backtick token (call arguments removed) = source name, cell 2 backtick tokens = Vetra names, a status word in a later cell (stub, blocked, not built) is passed on.
# Output: language<TAB>key<TAB>vetra names (space separated)<TAB>status<TAB>document. key = source name with "::" and "/" as ".", a second key of its last two components.
BEGIN { FS = "|" }
function lang_of(h,   x) {
    x = tolower(h); gsub(/[ `*]/, "", x)
    if (x == "python") return "python"
    if (x == "java") return "java"
    if (x == "rust") return "rust"
    if (x == "go" || x == "golang") return "go"
    if (x == "c") return "c"
    if (x == "c++" || x == "cpp") return "cpp"
    if (x == "javascript" || x == "js") return "javascript"
    if (x == "typescript") return "typescript"
    if (x == "fortran") return "fortran"
    return ""
}
FNR == 1 { lang = ""; hdr = 0; doc = FILENAME; if (index(doc, DOCS "/") == 1) doc = substr(doc, length(DOCS) + 2) }
!/^\|/ { hdr = 0 }
/^\|/ {
    if ($0 ~ /^\| *:?-+/) { hdr = 2; next }
    if (hdr == 0 || hdr == 3) { lang = lang_of($2); hdr = 1; vcol = 0; for (i = 3; i <= NF - 1; i++) if (tolower($i) ~ /vetra/) { vcol = i; break }; if (vcol == 0) lang = ""; next }
    if (hdr == 1) hdr = 2
    if (lang == "" || vcol == 0) next
    c1 = $2; c2 = $vcol
    if (!match(c1, /`[^`]+`/)) next
    s = substr(c1, RSTART + 1, RLENGTH - 2)
    sub(/[ (<\[].*$/, "", s); gsub(/::|\//, ".", s)
    if (s !~ /^[A-Za-z_][A-Za-z0-9_.]*$/) next
    v = ""
    while (match(c2, /`[^`]+`/)) {
        t = substr(c2, RSTART + 1, RLENGTH - 2); c2 = substr(c2, RSTART + RLENGTH)
        if (match(t, /^[A-Za-z_][A-Za-z0-9_]*/)) { w = substr(t, 1, RLENGTH); if (index(" " v " ", " " w " ") == 0) v = v (v == "" ? "" : " ") w }
    }
    if (v == "") next
    st = ""
    for (i = 3; i <= NF - 1; i++) if (i != vcol) { x = tolower($i); if (x ~ /(^|[^a-z])(stub|blocked|not built)/) { st = "stub"; if (x ~ /blocked|not built/) st = "blocked"; break } }
    k = s; n = split(s, p, "."); k2 = (n >= 2) ? p[n - 1] "." p[n] : ""
    print lang "\t" s "\t" v "\t" st "\t" doc
    if (k2 != "" && k2 != s) print lang "\t" k2 "\t" v "\t" st "\t" doc
}
