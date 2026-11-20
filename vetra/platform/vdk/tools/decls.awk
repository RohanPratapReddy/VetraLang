# decls.awk : lists the declarations of one Vetra-0 source file (POSIX awk). Shared by amalgam.sh and lint_names.sh.
# Usage: awk -f decls.awk -v label=<name shown in output> <file>
# Output, one tab-separated record per line:  kind  name  label  line  extra
#   fn      <name>  ...  <first line>  <parameter count>        function  $fn:"name"(params) -> type { ... }
#   fnlen   <name>  ...  <first line>  <lines of the function, signature to closing brace>
#   struct  <name>  ...  <line>        0
#   field   <name>  ...  <line>        <struct name>
#   buf     <name>  ...  <line>        0                        $buf[type:size] name;
#   param   <name>  ...  <line>        <function name>
#   local   <name>  ...  <line>        <function name>          $var: type name <- value;
# Comments ('#' to end of line and /? ... ?/ blocks) are ignored; string contents are kept (function names live in strings).

function strip(line,   out, i, n, c, two, j, d) {
    n = length(line); out = ""; i = 1
    while (i <= n) {
        c = substr(line, i, 1); two = substr(line, i, 2)
        if (inblock) {
            if (two == "?/") { inblock = 0; i += 2 } else i++
            continue
        }
        if (two == "/?") { inblock = 1; i += 2; out = out " "; continue }
        if (c == "#") break
        if (c == "\"") {
            j = i + 1
            while (j <= n) {
                d = substr(line, j, 1)
                if (d == "\\") { j += 2; continue }
                if (d == "\"") break
                j++
            }
            out = out substr(line, i, j - i + 1); i = j + 1
            continue
        }
        out = out c; i++
    }
    return out
}
function nostr(s) { gsub(/"([^"\\]|\\.)*"/, "\"\"", s); return s }
function lastword(s) {
    gsub(/^[ \t]+|[ \t]+$/, "", s)
    if (match(s, /[A-Za-z0-9_]+$/)) return substr(s, RSTART, RLENGTH)
    return ""
}
function emit(kind, name, ln, extra) { printf "%s\t%s\t%s\t%d\t%s\n", kind, name, label, ln, extra }
function count(s, ch,   n, i) { n = 0; for (i = 1; i <= length(s); i++) if (substr(s, i, 1) == ch) n++; return n }

function params(sig, fname, ln,   p, np, k, w, body) {
    body = sig
    sub(/^[^(]*\(/, "", body); sub(/\).*$/, "", body)
    gsub(/^[ \t]+|[ \t]+$/, "", body)
    if (body == "") return 0
    np = split(body, p, ",")
    for (k = 1; k <= np; k++) {
        w = lastword(p[k])
        if (w != "") emit("param", w, ln, fname)
    }
    return np
}

{
    code = strip($0)
    ns = nostr(code)
    if (pending == "struct") {                   # continuation of a multi-line struct
        stext = stext " " code
        sdepth += count(ns, "{") - count(ns, "}")
        if (sdepth <= 0) { flush_struct(); pending = "" }
        next
    }
    if (pending == "fn") {                       # collecting a multi-line signature
        sig = sig " " code
        if (index(ns, ")") > 0) {
            emit("fn", fname, fline, params(sig, fname, fline)); pending = ""
        }
    } else if (depth == 0 && match(code, /\$fn:[ \t]*"[A-Za-z0-9_]*"/)) {
        s = substr(code, RSTART, RLENGTH); sub(/^[^"]*"/, "", s); sub(/".*$/, "", s)
        fname = s; fline = NR; infn = 1
        sig = substr(code, RSTART + RLENGTH)
        if (index(sig, ")") > 0) emit("fn", fname, fline, params(sig, fname, fline))
        else pending = "fn"
    } else if (depth == 0 && match(code, /\$struct:[ \t]*[A-Za-z0-9_]+/)) {
        s = substr(code, RSTART, RLENGTH); sub(/^\$struct:[ \t]*/, "", s)
        sname = s; sline = NR
        stext = substr(code, RSTART + RLENGTH); sdepth = count(nostr(stext), "{") - count(nostr(stext), "}")
        emit("struct", sname, NR, 0)
        if (index(stext, "{") > 0 && sdepth <= 0) flush_struct(); else pending = "struct"
        next
    } else if (depth == 0 && match(code, /\$buf\[[^]]*\][ \t]*[A-Za-z0-9_]+/)) {
        s = substr(code, RSTART, RLENGTH); sub(/^[^]]*\][ \t]*/, "", s)
        emit("buf", s, NR, 0)
    }
    if (infn) {
        t = ns
        while (match(t, /\$var:[ \t]*[A-Za-z0-9_]+[ \t]+[A-Za-z0-9_]+/)) {
            s = substr(t, RSTART, RLENGTH); sub(/^\$var:[ \t]*[A-Za-z0-9_]+[ \t]+/, "", s)
            emit("local", s, NR, fname)
            t = substr(t, RSTART + RLENGTH)
        }
    }
    d0 = depth
    depth += count(ns, "{") - count(ns, "}")
    if (infn && pending == "" && depth <= 0 && (d0 > 0 || index(ns, "{") > 0)) {
        emit("fnlen", fname, fline, NR - fline + 1); infn = 0; depth = 0
    }
}
function flush_struct(   fields, nf, k, w, body) {
    body = stext
    sub(/^[^{]*\{/, "", body); sub(/\}[^}]*$/, "", body)
    nf = split(body, fields, ";")
    for (k = 1; k <= nf; k++) {
        w = lastword(fields[k])
        if (w != "") emit("field", w, sline, sname)
    }
}
