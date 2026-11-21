# status_defs.awk : name index of the Vetra std tree (POSIX awk). Input: the file vpi_dirs (one module folder per line, relative to STD) then every .vtra file under STD.
# Output lines: D<TAB>module<TAB>name<TAB>kind<TAB>part file<TAB>stub (0/1)   a definition ($fn, $const, $struct, $enum, $trait, $static, enumerator)
#               X<TAB>module<TAB>name                                         a name of an explicit $export list
#               A<TAB>module                                                  the module exports $all
# A module is the nearest folder at or above the file that holds a vpi.vtra, else the folder of the file.
# A function is a stub when its body (at most six lines) mentions NOT_IMPLEMENTED.
BEGIN { FS = "\n" }
FILENAME == VPIDIRS { vpi[$0] = 1; next }
FNR == 1 {
    flush_fn()
    f = FILENAME; if (index(f, STD "/") == 1) f = substr(f, length(STD) + 2)
    d = f; sub(/\/[^\/]*$/, "", d); if (d == f) d = ""
    mod = d
    while (mod != "") { if (mod in vpi) break; if (!sub(/\/?[^\/]*$/, "", mod)) break }
    if (mod == "" || !(mod in vpi)) mod = d
    inexp = 0; inenum = 0
}
function flush_fn() {
    if (curfn != "") printf "D\t%s\t%s\tfn\t%s\t%d\n", curmod, curfn, curpart, (curstub && curlines <= 6) ? 1 : 0
    curfn = ""
}
function emit(kind, name) { printf "D\t%s\t%s\t%s\t%s\t0\n", mod, name, kind, f }
{
    line = $0
    if (curfn != "") {
        curlines++
        if (line ~ /NOT_IMPLEMENTED/) curstub = 1
        if (line ~ /^[$][a-z]/ && curlines > 1 || line ~ /^}/) { if (line ~ /^}/ && line ~ /NOT_IMPLEMENTED/) curstub = 1; flush_fn() }
        else if (curlines > 12) flush_fn()
    }
    if (inexp) {
        t = line; e = (t ~ /;/); sub(/;.*$/, "", t); xs = xs " " t
        if (e) { inexp = 0; finish_exp() }
        next
    }
    if (line ~ /^[$]export:/) {
        t = line; sub(/^[$]export: */, "", t); e = (t ~ /;/); sub(/;.*$/, "", t); xs = t
        if (e) finish_exp(); else inexp = 1
        next
    }
    if (inenum) {
        s = line; if (s ~ /}/) { inenum = 0; sub(/}.*$/, "", s) }
        enum_names(s); next
    }
    if (line ~ /^[$](const_time |async |pub |unsafe )*fn: *"?[A-Za-z_]/) {
        flush_fn()
        s = line; sub(/^[$][^:]*: *"?/, "", s); match(s, /^[A-Za-z_][A-Za-z0-9_]*/); n = substr(s, 1, RLENGTH)
        curfn = n; curmod = mod; curpart = f; curlines = 1; curstub = (line ~ /NOT_IMPLEMENTED/); 
        if (line ~ /}[ \t]*$/ && line ~ /{/) flush_fn()
        next
    }
    if (line ~ /^[$]const: /) {
        s = line; sub(/<-.*$/, "", s); sub(/[ \t;]+$/, "", s); n = s; sub(/^.*[ \t]/, "", n)
        if (n ~ /^[A-Za-z_][A-Za-z0-9_]*$/) emit("const", n)
        next
    }
    if (line ~ /^[$](struct|trait): */) {
        k = (line ~ /^[$]struct/) ? "struct" : "trait"
        s = line; sub(/^[$][a-z]+: */, "", s); match(s, /^[A-Za-z_][A-Za-z0-9_]*/)
        if (RLENGTH > 0) emit(k, substr(s, 1, RLENGTH))
        next
    }
    if (line ~ /^[$]static: /) {
        s = line; sub(/<-.*$/, "", s); sub(/[ \t;]+$/, "", s); n = s; sub(/^.*[ \t]/, "", n)
        if (n ~ /^[A-Za-z_][A-Za-z0-9_]*$/) emit("static", n)
        next
    }
    if (line ~ /^[$]enum: */) {
        s = line; sub(/^[$]enum: */, "", s); match(s, /^[A-Za-z_][A-Za-z0-9_]*/)
        if (RLENGTH > 0) emit("enum", substr(s, 1, RLENGTH))
        if (index(s, "{") > 0) {
            r = substr(s, index(s, "{") + 1)
            if (r ~ /}/) { sub(/}.*$/, "", r) } else inenum = 1
            enum_names(r)
        }
        next
    }
}
function enum_names(r,   n, a, i, g) {
    n = split(r, a, ",")
    for (i = 1; i <= n; i++) { g = a[i]; sub(/=.*$/, "", g); gsub(/[ \t]/, "", g); if (g ~ /^[A-Za-z_][A-Za-z0-9_]*$/) emit("enumerator", g) }
}
function finish_exp(   n, a, i, g) {
    if (xs ~ /[$]all/) { printf "A\t%s\n", mod; return }
    gsub(/[{}]/, " ", xs)
    n = split(xs, a, ",")
    for (i = 1; i <= n; i++) { g = a[i]; gsub(/[ \t]/, "", g); sub(/^[$][a-z]+:/, "", g); if (g ~ /^[A-Za-z_][A-Za-z0-9_]*$/) printf "X\t%s\t%s\n", mod, g }
}
END { flush_fn() }
