#!/bin/sh
# scan_pdf_text.sh : independent scan of the extracted text of an owner document (POSIX sh + awk).
# Usage: sh scan_pdf_text.sh TEXT_FILE
# Output rows "page<TAB>name<TAB>ecosystem<TAB>kind" for: "Name: description" phrases (algorithm family names, ecosystem topic),
# "pip install X" (python library), "import X" and "from X import" lines (python module), "#include <X>" (c or cpp header), "std::X" (cpp template).
export LC_ALL=C
[ -f "$1" ] || { echo "scan_pdf_text.sh: no such file: $1" >&2; exit 2; }
awk 'BEGIN { RS = "\f"; FS = "\n"; stop = "^(User prompt|Response|Sources|Note|Tip|Why|How|Step|Example|Formula|Where|Because|Instead|If|When|Once|For|The|This|In|It|Notice|Pitfall|Summary|Key|Result)([^A-Za-z]|$)" }
{
    page = NR
    for (i = 1; i <= NF; i++) {
        l = $i; gsub(/^[ \t]+/, "", l); gsub(/[ \t]+/, " ", l)
        if (l == "") continue
        if (l ~ stop) { } else if (match(l, /^[A-Z][A-Za-z0-9 ,&()\/+.\47*-]{2,90}: /)) { n = substr(l, 1, RLENGTH - 2); print page "\t" n "\ttopic\talgorithm" }
        if (match(l, /pip install [A-Za-z0-9_.\[\]-]+/)) { n = substr(l, RSTART + 12, RLENGTH - 12); sub(/\[.*$/, "", n); if (n != "" && n !~ /-$/) print page "\t" n "\tpython\tlibrary" }
        if (l ~ /^(import|from) [A-Za-z_][A-Za-z0-9_.]* ?/ && l !~ /^from your/) { n = l; sub(/^(import|from) /, "", n); sub(/[ ,].*$/, "", n); if (n ~ /^[A-Za-z_][A-Za-z0-9_.]*$/ && n != "import" && n != "the" && n != "a") print page "\t" n "\tpython\tmodule" }
        t = l
        while (match(t, /#include *[<"][A-Za-z0-9_.\/]+[>"]/)) { h = substr(t, RSTART, RLENGTH); t = substr(t, RSTART + RLENGTH); sub(/#include *[<"]/, "", h); sub(/[>"]$/, "", h); print page "\t" h "\t" ((h ~ /\.h$/) ? "c" : "cpp") "\theader" }
        t = l
        while (match(t, /std::[a-z_0-9]+/)) { h = substr(t, RSTART, RLENGTH); t = substr(t, RSTART + RLENGTH); if (h != "std::") print page "\t" h "\tcpp\ttemplate" }
    }
}' "$1" | sort -u -t '	' -k2,2 -k3,3 -k4,4 | sort -n -t '	' -k1,1
