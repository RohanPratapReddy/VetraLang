#!/bin/sh
# extract_errors.sh : scan every .vtra file of the vetra tree for error constants and band comments and print a tab separated seed on stdout
# (POSIX sh + awk, deterministic, nothing is written into the repository).
#
# Usage: sh extract_errors.sh [-r VETRA] [-d DOCS]
#   -r  the vetra directory                 (default: the one that holds this tools directory)
#   -d  the conventions document of the registry bands  (default: ../docs/conventions/error-handling-and-diagnostics.md next to the vetra directory)
# Lines (fields separated by a tab):
#   D lo hi owner      a band of the master band table of the document (namespace zero); owner is the text of the Domain column, "-" marks a reserved band
#   C module file line name value     an error constant: `$const: <type> NAME <- value;` where NAME is ERR_x, E_x, x_ERR_y or x_E_y and value is an integer
#                      literal (decimal or hex), `0 - n` or `-n`; value 0 is a success status and is not a registered code
#   A module file line name target    a constant whose value is an alias expression (an enum member cast): carries no code of its own
#   X module file line name text      a constant of an error name whose value is none of the forms above (the checker fails when any exists)
#   N module file line name value     an errno mirror: a negative value of at most 200 whose name carries no ERR part (OS bridge tables keep errno, not the registry)
#   B module file line lo hi          a band comment `E<lo>..E<hi>` in a comment line
# module = the nearest ancestor directory that holds vpi.vtra (relative to the vetra directory), else the directory of the file.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
DOC=
while getopts r:d: o; do case $o in r) VETRA=$OPTARG ;; d) DOC=$OPTARG ;; *) echo "usage: extract_errors.sh [-r VETRA] [-d DOCS]" >&2; exit 2 ;; esac; done
[ -n "$DOC" ] || DOC=$VETRA/../docs/conventions/error-handling-and-diagnostics.md
[ -d "$VETRA" ] || { echo "extract_errors.sh: no such directory: $VETRA" >&2; exit 2; }
export LC_ALL=C
TMP=$(mktemp -d "${TMPDIR:-/tmp}/errx.XXXXXX") || exit 99
trap 'rm -rf "$TMP"' EXIT
trap 'exit 130' INT TERM
cd "$VETRA" || exit 2
find . -name vpi.vtra | sed 's|^\./||; s|/vpi\.vtra$||' | sort > "$TMP/pkgs"
find . -type f -name '*.vtra' | sed 's|^\./||' | sort > "$TMP/files"
if [ -f "$DOC" ]; then
    awk '/^### 8\.2\.1/ { stop = 1 } !stop && /^\| `E[0-9]+`–`E[0-9]+` \|/ {
        s = $0; sub(/^\| `E/, "", s); lo = s; sub(/`.*/, "", lo); sub(/^[0-9]+`–`E/, "", s); hi = s; sub(/`.*/, "", hi)
        sub(/^[0-9]+` \| */, "", s); dom = s; sub(/ *\|.*/, "", dom); gsub(/\t/, " ", dom)
        gsub(/\*/, "", dom); if (tolower(dom) ~ /^reserved/) dom = "-"
        sub(/^[0-9]+` *\| */, "", dom); print "D\t" lo "\t" hi "\t" dom }' "$DOC" | sed 's/`//g' | cut -c1-120
fi
awk -v pk="$TMP/pkgs" '
function modof(f,   d, k) { d = f; while ((k = match(d, /\/[^\/]*$/)) > 0) { d = substr(d, 1, k - 1); if (d in pkg) return d } ; d = f; sub(/\.vtra$/, "", d); return d }
BEGIN { while ((getline l < pk) > 0) pkg[l] = 1 }
FNR == 1 { mod = modof(FILENAME) }
{
    line = $0
    t = line; sub(/^[ \t]+/, "", t)
    if (t ~ /^#/) {
        s = t
        while (match(s, /E[0-9]+\.\.E?[0-9]+/)) {
            r = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH)
            lo = r; sub(/\.\..*/, "", lo); sub(/^E/, "", lo); hi = r; sub(/^[^.]*\.\./, "", hi); sub(/^E/, "", hi)
            if (lo + 0 <= hi + 0) print "B\t" mod "\t" FILENAME "\t" FNR "\t" lo "\t" hi
        }
        next
    }
    s = line
    while (match(s, /\$const:[ \t]*[A-Za-z0-9_]+[ \t]+[A-Za-z0-9_]+[ \t]*<-[ \t]*[^;]*;/)) {
        c = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH)
        sub(/^\$const:[ \t]*[A-Za-z0-9_]+[ \t]+/, "", c)
        name = c; sub(/[ \t]*<-.*/, "", name)
        if (name !~ /^(ERR|E)_/ && name !~ /_(ERR|E)_/) continue
        if (name ~ /_BAND_(FIRST|LAST)$/) continue
        v = c; sub(/^[^<]*<-[ \t]*/, "", v); sub(/[ \t]*;$/, "", v)
        if (v ~ /^[0-9]+$/ || v ~ /^0[xX][0-9a-fA-F]+$/) { n = v + 0; if (v ~ /^0[xX]/) { n = 0; h = tolower(substr(v, 3)); for (i = 1; i <= length(h); i++) n = n * 16 + index("0123456789abcdef", substr(h, i, 1)) - 1 } ; if (n == 0) continue; print "C\t" mod "\t" FILENAME "\t" FNR "\t" name "\t" n }
        else if (v ~ /^0[ \t]*-[ \t]*[0-9]+$/ || v ~ /^-[ \t]*[0-9]+$/) { sub(/^0[ \t]*-[ \t]*/, "", v); sub(/^-[ \t]*/, "", v); if (v + 0 == 0) continue; kind = (v + 0 <= 200 && name !~ /^(ERR|[A-Z0-9]+_ERR)_/) ? "N" : "C"; print kind "\t" mod "\t" FILENAME "\t" FNR "\t" name "\t-" (v + 0) }
        else if (v ~ /::/) print "A\t" mod "\t" FILENAME "\t" FNR "\t" name "\t" v
        else print "X\t" mod "\t" FILENAME "\t" FNR "\t" name "\t" v
    }
}' $(cat "$TMP/files")
