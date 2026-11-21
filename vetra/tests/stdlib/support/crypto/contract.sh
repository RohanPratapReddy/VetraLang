#!/bin/sh
# contract.sh MODULE DOCSTEM TABLE : layer 1 (contract) check of a std/crypto module (POSIX sh + awk).
#   MODULE  module stem under std/crypto (facade MODULE.vtra and parts folder MODULE/)
#   DOCSTEM the document file name without .md under docs/std/crypto
#   TABLE   <suite>/contract.table: lines "symbol|section" of symbols the implementation must declare
# Checks: (1) every symbol of the table is declared in the module or its parts as a $fn, $struct, $enum or $const;
#         (2) every symbol of the $export lists of the document (doc_exports.awk, the independent oracle) is either declared or named in
#             the GAPS.md of the parts folder (any word match), otherwise it is reported as UNACCOUNTED.
# Output: one line per violation; last line "contract: N violations". Exit 0 when clean.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
MODULE=$1; DOC=$VETRA/../docs/std/crypto/$2.md; TABLE=$3
SRC=$VETRA/std/crypto
TMP=$(mktemp -d "${TMPDIR:-/tmp}/contract.XXXXXX") || exit 99
trap 'rm -rf "$TMP"' EXIT
{ cat "$SRC/$MODULE.vtra" 2>/dev/null; find "$SRC/$MODULE" -name "*.vtra" 2>/dev/null | LC_ALL=C sort | xargs cat 2>/dev/null; } > "$TMP/all.vtra"
awk '{ s = $0; sub(/#.*/, "", s)
  while (match(s, /\$(fn|struct|enum|const):[ \t]*("[A-Za-z_][A-Za-z0-9_]*"|[A-Za-z_][A-Za-z0-9_]*)/)) {
    w = substr(s, RSTART, RLENGTH); sub(/^[^:]*:[ \t]*/, "", w); gsub(/"/, "", w); print w; s = substr(s, RSTART + RLENGTH) } }' "$TMP/all.vtra" | sort -u > "$TMP/declared"
# enum members and typed constants count as declared names too
awk '/^\$const:/ { print $3 }' "$TMP/all.vtra" | sort -u >> "$TMP/declared"
awk '/^\$static:/ { print $3 }' "$TMP/all.vtra" | sort -u >> "$TMP/declared"
awk '/^\$enum:/ { s = $0; sub(/.*\{/, "", s); sub(/\}.*/, "", s); n = split(s, p, ","); for (i = 1; i <= n; i++) { gsub(/[ \t]/, "", p[i]); sub(/=.*/, "", p[i]); if (p[i] != "") print p[i] } }
     /^    [A-Z][A-Za-z0-9_]* = [0-9]+,?$/ { s = $1; print s }' "$TMP/all.vtra" | sort -u >> "$TMP/declared"
sort -u "$TMP/declared" -o "$TMP/declared"
viol=0
while IFS='|' read -r sym sec; do
    case $sym in ''|'#'*) continue ;; esac
    grep -qx "$sym" "$TMP/declared" || { echo "MISSING $sym ($sec)"; viol=$((viol + 1)); }
done < "$TABLE"
GAPS=$VETRA/../docs/.vetra/std/crypto/$MODULE/GAPS.md
( cd "$VETRA/tests/tools" && awk -f doc_common.awk -f doc_exports.awk "$DOC" ) | awk -F'|' '$1 == "X" { print $5 "|" $3 }' | sort -u > "$TMP/exports"
while IFS='|' read -r sym sec; do
    grep -qx "$sym" "$TMP/declared" && continue
    if [ -f "$GAPS" ] && grep -qw -- "$sym" "$GAPS"; then continue; fi
    echo "UNACCOUNTED $sym ($sec)"; viol=$((viol + 1))
done < "$TMP/exports"
echo "contract: $viol violations"
[ "$viol" -eq 0 ]
