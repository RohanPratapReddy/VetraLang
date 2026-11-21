#!/bin/sh
# token_roundtrip.sh TOKENS_BINARY VETRA_DIR [LIMIT] : lex every .vtra file, print the canonical text (the token texts joined by one space), lex that text again and compare the
# token kinds and texts (lines differ by design). Files with a bad token are skipped (their canonical text is not defined). Prints "token round trip: files N, equal E, skipped S, different D".
TF=$1; VETRA=$2; LIMIT=${3:-100000}
T=$(mktemp -d "${TMPDIR:-/tmp}/fetok.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
export LC_ALL=C
n=0; eq=0; sk=0; df=0
for f in $(find "$VETRA" -name '*.vtra' -type f | sort | head -n "$LIMIT"); do
    n=$((n + 1))
    "$TF" < "$f" > "$T/a" 2>/dev/null
    if awk '$1 == 99 || $1 == 98 {f = 1} END {exit !f}' "$T/a"; then sk=$((sk + 1)); continue; fi
    awk '{ t = $0; sub(/^[0-9]+ [0-9]+ /, "", t); out = ""; i = 1
          while (i <= length(t)) { c = substr(t, i, 1); if (c == "\\") { d = substr(t, i + 1, 1); out = out (d == "n" ? "\n" : d == "r" ? "\r" : "\\"); i += 2 } else { out = out c; i++ } }
          printf " %s", out }' "$T/a" > "$T/canon.vtra"
    "$TF" < "$T/canon.vtra" > "$T/b" 2>/dev/null
    if [ "$(awk '{t = $0; sub(/^[0-9]+ [0-9]+ /, "", t); print $1 " " t}' "$T/a" | md5sum)" = "$(awk '{t = $0; sub(/^[0-9]+ [0-9]+ /, "", t); print $1 " " t}' "$T/b" | md5sum)" ]; then eq=$((eq + 1)); else df=$((df + 1)); echo "different: $f"; fi
done
echo "token round trip: files $n, equal $eq, skipped $sk, different $df"
[ $df -eq 0 ]
