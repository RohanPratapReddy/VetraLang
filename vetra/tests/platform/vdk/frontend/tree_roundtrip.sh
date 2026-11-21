#!/bin/sh
# tree_roundtrip.sh TOKENS_BINARY TREE_BINARY VETRA_DIR [LIMIT] : parse tree round trip through the canonical form. The canonical text of a unit is its token texts joined by one space
# (the printer of token_roundtrip.sh); the canonical text is parsed again and the two trees (node kind, first token index, subtree end, preorder) must be equal. Units that do not parse,
# have a bad token or hold a trailing virtual token are skipped. Prints "tree round trip: files N, equal E, skipped S, different D".
TF=$1; TR=$2; VETRA=$3; LIMIT=${4:-100000}
T=$(mktemp -d "${TMPDIR:-/tmp}/fetree.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
export LC_ALL=C
n=0; eq=0; sk=0; df=0
for f in $(find "$VETRA" -name '*.vtra' -type f | sort | head -n "$LIMIT"); do
    n=$((n + 1))
    "$TR" < "$f" > "$T/a" 2>/dev/null || { sk=$((sk + 1)); continue; }
    "$TF" < "$f" > "$T/tok" 2>/dev/null
    awk '$1 == 99 || $1 == 98 {f = 1} END {exit !f}' "$T/tok" && { sk=$((sk + 1)); continue; }
    awk '{ t = $0; sub(/^[0-9]+ [0-9]+ /, "", t); out = ""; i = 1
          while (i <= length(t)) { c = substr(t, i, 1); if (c == "\\") { d = substr(t, i + 1, 1); out = out (d == "n" ? "\n" : d == "r" ? "\r" : "\\"); i += 2 } else { out = out c; i++ } }
          printf " %s", out }' "$T/tok" > "$T/canon.vtra"
    "$TR" < "$T/canon.vtra" > "$T/b" 2>/dev/null
    if cmp -s "$T/a" "$T/b"; then eq=$((eq + 1)); else df=$((df + 1)); echo "different: $f"; fi
done
echo "tree round trip: files $n, equal $eq, skipped $sk, different $df"
[ $df -eq 0 ]
