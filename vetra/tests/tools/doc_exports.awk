# doc_exports.awk : the expected-symbol oracle of a document: its $export lists and its error codes.
# Usage: awk -f doc_common.awk -f doc_exports.awk FILE...
# Output, sorted by the caller, one line per item, fields separated by "|":
#   X|<doc stem>|<section id>|<category>|<symbol>     a symbol of a "$export: { $category: { a, b } }" block inside a ```vetra block
#   E|<doc stem>|<section id>|<code>                  a numeric code E#### (four or five digits) found in a table row outside fences,
#                                                     or in an enum member line "ERR_X = 12345" inside a fence (the number is the code)
#   N|<doc stem>|<section id>|<name>                  a symbolic code ERR_* found in a table row or an enum member line
#   L|<doc stem>|<section id>|<name>                  a legacy ordinal such as ERR_MEM_001 (name ends in digits); informational only
# Every item is reported once per document, in the section of its first occurrence. A range "E13960..E13979" is not a code.
function strip(s,   n, i, c, q) {
    if (index(s, "#") == 0) return s
    n = length(s); q = 0
    for (i = 1; i <= n; i++) { c = substr(s, i, 1); if (c == "\"") q = !q; else if (c == "#" && !q) return substr(s, 1, i - 1) }
    return s
}
function emit(kind, key, extra) {
    k = kind "|" dc_stemname "|" key
    if (k in done) return
    done[k] = 1
    print kind "|" dc_stemname "|" dc_cur "|" extra
}
function codes(s, kind,   t, m) {
    gsub(/E[0-9][0-9][0-9][0-9][0-9]?\.\.E[0-9][0-9][0-9][0-9][0-9]?/, " ", s)
    t = s
    while (match(t, /(^|[^A-Za-z0-9_])E[0-9][0-9][0-9][0-9][0-9]?([^A-Za-z0-9_]|$)/)) {
        m = substr(t, RSTART, RLENGTH); gsub(/[^E0-9]/, "", m); sub(/^[^E]*/, "", m)
        emit("E", m, m)
        t = substr(t, RSTART + RLENGTH - 1)
    }
    t = s
    while (match(t, /ERR_[A-Z0-9_]+[A-Z0-9]/)) {
        m = substr(t, RSTART, RLENGTH)
        if (m ~ /_[0-9]+$/) emit("L", m, m); else emit("N", m, m)
        t = substr(t, RSTART + RLENGTH)
    }
}
FNR == 1 { dc_reset(); inexp = 0; depth = 0 }
{
    dc_line($0)
    if (dc_kind == "code") {
        c = strip($0)
        if (!inexp && c ~ /^[ \t]*\$export:[ \t]*\{/) { inexp = 1; depth = 0; cat = "" }
        if (inexp) {
            # walk the characters: "$name: {" opens a category, "}" closes, words are symbols
            t = c
            sub(/^[ \t]*\$export:/, "", t)
            while (t != "") {
                if (match(t, /^[ \t,;]+/)) { t = substr(t, RLENGTH + 1); continue }
                ch = substr(t, 1, 1)
                if (ch == "{") { depth++; t = substr(t, 2); continue }
                if (ch == "}") { depth--; if (depth == 1) cat = ""; if (depth <= 0) { inexp = 0; break } t = substr(t, 2); continue }
                if (match(t, /^\$?[A-Za-z_][A-Za-z0-9_]*[ \t]*:/)) {
                    w = substr(t, 1, RLENGTH); sub(/[ \t]*:$/, "", w); sub(/^\$/, "", w)
                    cat = w; t = substr(t, RLENGTH + 1); continue
                }
                if (match(t, /^\$?[A-Za-z_][A-Za-z0-9_:]*/)) {
                    w = substr(t, 1, RLENGTH)
                    if (depth >= 2) emit("X", cat "|" w, cat "|" w)
                    t = substr(t, RLENGTH + 1); continue
                }
                t = substr(t, 2)
            }
        }
        if (c ~ /^[ \t]*ERR_[A-Z0-9_]+[ \t]*=[ \t]*[0-9]+/) codes(c, "enum")
    } else if (dc_kind == "text" && $0 ~ /^[ \t]*\|/) {
        codes($0, "table")
    }
}
