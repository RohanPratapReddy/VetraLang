# java_rows.awk : javap -protected -constants output of the exported classes of one module as raw ledger rows (POSIX awk).
# Usage: javap ... | awk -v module=java.base -f java_rows.awk
# Output: package TAB Class.member TAB kind TAB signature TAB arity TAB notes   (unit = package; nested classes are Outer.Inner)
# Kinds: trait (interface), enum, class, enumerator (constant of an enum), constant (static final field), variable (other field),
#        function (static method), method (instance method, constructor as Class.<init>).
function strip_generics(s,   o, d, i, c) {
    o = ""; d = 0
    for (i = 1; i <= length(s); i++) { c = substr(s, i, 1); if (c == "<") d++; else if (c == ">") d--; else if (d == 0) o = o c }
    return o
}
function arity_of(sig,   p, q, i, c, d, n, body, nonempty) {
    p = index(sig, "(")
    body = ""; d = 0; q = 0
    for (i = p + 1; i <= length(sig); i++) {
        c = substr(sig, i, 1)
        if (c == "(") q++
        if (c == ")") { if (q == 0) break; q-- }
        body = body c
    }
    gsub(/[ \t]/, "", body)
    if (body == "") return 0
    n = 1; d = 0
    for (i = 1; i <= length(body); i++) { c = substr(body, i, 1); if (c == "<") d++; else if (c == ">") d--; else if (c == "," && d == 0) n++ }
    return n
}
function emit(k, nm, sig, ar, no) {
    gsub(/[\t\r]/, " ", sig)
    print pkg "\t" nm "\t" k "\t" sig "\t" ar "\t" "module=" module (no != "" ? ";" no : "")
}
/^Compiled from/ || /^$/ { next }
/^[^ ].*\{$/ {
    line = $0; sub(/ \{$/, "", line)
    skipcls = 0
    if (line !~ /(^| )(public|protected)( |$)/) { skipcls = 1; incls = 0; next }
    h = line
    tk = ""
    isenum = 0; iskind = "class"; ann = 0
    if (h ~ / @interface /) { iskind = "trait"; ann = 1 }
    else if (h ~ /(^| )interface /) iskind = "trait"
    else if (h ~ / extends java\.lang\.Enum</) { iskind = "enum"; isenum = 1 }
    s = h
    sub(/^.*(class|interface) /, "", s)
    nm = s; sub(/[ <].*$/, "", nm)
    fq = nm
    pkg = nm; sub(/\.[^.]*$/, "", pkg)
    simple = nm; sub(/^.*\./, "", simple)
    gsub(/\$/, ".", simple)
    cls = simple
    incls = 1
    no = (ann ? "annotation" : "")
    if (h ~ / extends java\.lang\.Record$/ || h ~ / extends java\.lang\.Record /) no = "record"
    if (h ~ /(^| )abstract /) no = (no == "" ? "abstract" : no ",abstract")
    if (h ~ /(^| )final /) no = (no == "" ? "final" : no ",final")
    if (h ~ /(^| )protected /) no = (no == "" ? "protected" : no ",protected")
    emit(iskind, cls, h, "", no)
    next
}
/^}/ { incls = 0; next }
/^  [^ ].*;$/ {
    if (!incls) next
    m = $0; sub(/^  /, "", m); sub(/;$/, "", m)
    if (m ~ /^static \{\}$/) next
    mods = ""
    vis = ""
    t = m
    while (match(t, /^(public|protected|private|static|final|abstract|synchronized|native|default|transient|volatile|strictfp) /)) {
        w = substr(t, 1, RLENGTH - 1); t = substr(t, RLENGTH + 1)
        if (w == "public") continue
        if (w == "protected") { vis = "protected"; continue }
        mods = mods " " w
    }
    if (vis == "" && m !~ /^public /) { }
    sm = (index(" " mods " ", " static ") > 0); fn = (index(" " mods " ", " final ") > 0)
    gsub(/^ /, "", mods); gsub(/ /, ",", mods)
    no = mods; if (vis != "") no = (no == "" ? vis : no "," vis)
    p = index(m, "(")
    if (p > 0) {
        head = substr(m, 1, p - 1)
        hs = strip_generics(head); gsub(/^[ ]+|[ ]+$/, "", hs)
        mn = hs; sub(/^.*[ ]/, "", mn)
        ar = arity_of(m)
        if (mn == fq || mn == simple || index(mn, ".") > 0 && substr(mn, length(mn) - length(simple) + 1) == simple && hs !~ / /) { emit("method", cls ".<init>", m, ar, no); next }
        emit(sm ? "function" : "method", cls "." mn, m, ar, no)
        next
    }
    fname = m; sub(/ = .*$/, "", fname); fs = strip_generics(fname); sub(/[ ]+$/, "", fs); sub(/^.*[ ]/, "", fs)
    ftype = strip_generics(m); sub(/ = .*$/, "", ftype)
    if (isenum && sm && fn && index(m, fq " " fs) > 0 && m !~ / = /) { emit("enumerator", cls "." fs, m, "", no); next }
    emit((sm && fn) ? "constant" : "variable", cls "." fs, m, "", no)
}
