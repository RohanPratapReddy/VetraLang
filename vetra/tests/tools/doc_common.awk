# doc_common.awk : shared markdown scanning for the document tools (POSIX awk; load with -f before the tool's own program).
#
# Contract
#   dc_reset()         call at the first line of every file (FNR == 1)
#   dc_line(s)         classify one line; afterwards dc_kind is one of
#                        open   a code fence opens   (dc_info = info string, dc_col0 = 1 when the fence starts in column one)
#                        close  the code fence closes
#                        code   a line inside a fence
#                        head   a heading of level 1 to 3 outside fences (dc_level, dc_text, dc_id, dc_num, dc_slug set)
#                        text   anything else (headings of level 4 and deeper are text)
#   dc_cur             id of the current section ("<stem>#front" before the first heading)
#   dc_stem(path)      file name without directory and without ".md"
#   dc_dirname(id)     file-system safe form of the part of a section id after the "#"
# Fences follow the CommonMark rule: an opener is three or more backticks (up to three leading spaces), its info string holds no
# backtick; the closer is a run of at least as many backticks and nothing else. Headings are ATX headings of level 1 to 3 that start
# in column one. A heading whose first word is a number path ("3.1", "3.1.", "5C.2", "2C-2E.") is numbered and its id is the path
# without the final dot; any other heading takes the number path of the nearest earlier numbered heading of a smaller level plus a
# slug of its text ("9.tests"); a repeated id gets "-2", "-3" ... appended.
function dc_stem(p,   n, a) {
    n = split(p, a, "/"); p = a[n]
    sub(/\.md$/, "", p)
    return p
}
function dc_reset(   k) {
    dc_fence = 0; dc_fl = 0
    for (k in dc_numat) delete dc_numat[k]
    for (k in dc_seen) delete dc_seen[k]
    dc_stemname = dc_stem(FILENAME)
    dc_cur = dc_stemname "#front"
    dc_seen[dc_cur] = 1
}
function dc_slug(t,   s) {
    s = tolower(t)
    gsub(/[^a-z0-9]+/, "-", s)
    sub(/^-+/, "", s)
    s = substr(s, 1, 32)
    sub(/-+$/, "", s)
    if (s == "") s = "section"
    return s
}
function dc_dirname(id,   s) {
    s = id
    sub(/^[^#]*#/, "", s)
    gsub(/[^A-Za-z0-9._-]/, "_", s)
    return s
}
function dc_line(s,   t, l, rest, w, i, n, id, pre, k, c, body) {
    dc_kind = "text"
    if (s ~ /^ ? ? ?`/) {
        t = s; sub(/^ */, "", t)
        l = 0
        while (substr(t, l + 1, 1) == "`") l++
        rest = substr(t, l + 1)
        if (l >= 3) {
            if (!dc_fence) {
                if (index(rest, "`") == 0) {
                    dc_fence = 1; dc_fl = l
                    dc_info = rest; sub(/^[ \t]+/, "", dc_info); sub(/[ \t]+$/, "", dc_info)
                    dc_col0 = (substr(s, 1, 1) == "`")
                    dc_kind = "open"
                    return
                }
            } else if (l >= dc_fl && rest ~ /^[ \t]*$/) {
                dc_fence = 0
                dc_kind = "close"
                return
            }
        }
    }
    if (dc_fence) { dc_kind = "code"; return }
    if (s ~ /^#(#?#?) /) {
        t = s; dc_level = 0
        while (substr(t, dc_level + 1, 1) == "#") dc_level++
        if (dc_level > 3) return
        t = substr(t, dc_level + 1)
        sub(/^[ \t]+/, "", t); sub(/[ \t]+$/, "", t)
        gsub(/\t/, " ", t)
        dc_text = t
        split(t, w, /[ \t]+/)
        dc_num = ""
        if (w[1] ~ /^[0-9]+[A-Za-z]?(\.[0-9]+[A-Za-z]?)*\.?$/ || w[1] ~ /^[0-9]+[A-Za-z]?-[0-9]+[A-Za-z]?\.?$/) {
            dc_num = w[1]; sub(/\.$/, "", dc_num)
        }
        for (k = dc_level; k <= 3; k++) delete dc_numat[k]
        if (dc_num != "") {
            id = dc_num
        } else {
            pre = ""
            for (k = dc_level - 1; k >= 1; k--) if (k in dc_numat) { pre = dc_numat[k]; break }
            id = (pre == "") ? dc_slug(t) : pre "." dc_slug(t)
        }
        if (dc_num != "") dc_numat[dc_level] = dc_num
        body = id; c = 1
        while ((dc_stemname "#" id) in dc_seen) { c++; id = body "-" c }
        dc_id = dc_stemname "#" id
        dc_seen[dc_id] = 1
        dc_cur = dc_id
        dc_kind = "head"
    }
}
