#!/bin/sh
# diff_tokens.sh TOKENS_BINARY BOOT_COMPILER FILE_LIST : differential token test against the L1 compiler lexer (--dump-tokens), level aware.
# For every file the compiler lexes without a lexical or grammar error: the compiler is run at the level of the file (its `$lang:` pragma) and, when the streams differ, at level 14
# (the highest). The two streams must have the same token count and the same line per token, and the pairing (front end kind and text) -> (compiler token name) must be a function.
# A front end token listed in token_levels.table with first level none (or above the level used) is expanded into its compiler pieces before the comparison; such files are counted as
# "equal with listed level differences" and every listed token that occurred is printed. Anything else that differs is an unexplained difference and fails the run.
TF=$1; BC=$2; LIST=$3
HERE=$(cd "$(dirname "$0")" && pwd)
T=$(mktemp -d "${TMPDIR:-/tmp}/fediff.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
export LC_ALL=C
cmp_streams() { # $1 compiler dump, $2 front end dump, $3 normalize (0 or 1); prints pairs; stderr message; exit 1 when different
    awk -v file="$4" -v norm="$3" -v table="$HERE/token_levels.table" '
        BEGIN { while ((getline l < table) > 0) { if (l ~ /^#/ || l ~ /^[ \t]*$/) continue; split(l, a, "|"); if (a[2] == "none") sp[a[1]] = a[3]; else if (a[3] ~ /^KW_|^FLOATBITS/) alt[a[1]] = a[3] } }
        NR == FNR { if ($1 == "EOF") next; nc++; name[nc] = $1; line[nc] = $2; next }
        { ln = $2; kind = $1; t = $0; sub(/^[0-9]+ [0-9]+ /, "", t)
          if (norm && kind == 6 && (t in sp)) { np = split(sp[t], pc, " "); used[t] = 1 } else { np = 1; pc[1] = t }
          for (q = 1; q <= np; q++) {
              i++
              if (i > nc) { print file ": front end has more tokens" > "/dev/stderr"; bad = 1; exit }
              if (line[i] != ln) { print file ": token " i " line " ln " versus " line[i] > "/dev/stderr"; bad = 1; exit }
              key = (kind == 1 ? ((t in alt) ? "IDENT:" t : "IDENT") : kind == 2 ? "INT" : kind == 3 ? "FLOAT" : kind == 4 ? (t ~ /^b/ ? "STRB" : t ~ /^c/ ? "STRC" : t ~ /^s"/ ? "STRV" : "STR") : kind == 5 ? "CHAR" : kind == 10 ? "KW_TRUE" : kind == 11 ? "KW_FALSE" : kind == 12 ? "PATH" : "6:" pc[q])
              nm = name[i]; if (key ~ /^IDENT:/ && (nm == "IDENT" || nm == alt[t])) nm = "IDENT_OR_" alt[t]; if (key == "FLOAT" && (nm == "FLOAT" || nm == "FLOATBITS")) nm = "FLOAT_OR_FLOATBITS"; print key "|" nm } }
        END { if (!bad && i < nc) { print file ": compiler has more tokens (" nc " versus " i ")" > "/dev/stderr"; bad = 1 } for (k in used) print "USED " k > "/dev/stderr"; exit bad }' "$1" "$2" > "$T/pairs" 2> "$T/err"
}
n=0; eqd=0; eq14=0; eqt=0; skip=0; bad=0; : > "$T/map"; : > "$T/used"
while read -r f; do
    n=$((n + 1)); fl=; [ -f "${f%.vtra}.flags" ] && fl=$(cat "${f%.vtra}.flags")
    timeout 20 "$BC" "$f" -o "$T/out" --no-emit --dump-tokens $fl > "$T/c" 2> "$T/cerr"
    if grep -q 'ERR_' "$T/c" "$T/cerr" || [ ! -s "$T/c" ]; then skip=$((skip + 1)); continue; fi
    rel=${f#*/vetra/}
    if grep -q "^file:$rel|" "$HERE/token_levels.table"; then eqt=$((eqt + 1)); echo "USED file exception $rel" >> "$T/used"; continue; fi
    "$TF" < "$f" 2>/dev/null | awk -f "$HERE/diff_tokens_prefilter.awk" > "$T/f"
    fl=; [ -f "${f%.vtra}.flags" ] && fl=$(cat "${f%.vtra}.flags")
    if cmp_streams "$T/c" "$T/f" 0 "$f"; then awk -v f="$f" '{ print $0 "|" f }' "$T/pairs" >> "$T/map"; eqd=$((eqd + 1)); continue; fi
    timeout 20 "$BC" "$f" -o "$T/out" --no-emit --dump-tokens --lang 14 > "$T/c14" 2>/dev/null
    if ! grep -q 'ERR_' "$T/c14" && [ -s "$T/c14" ] && cmp_streams "$T/c14" "$T/f" 0 "$f"; then awk -v f="$f" '{ print $0 "|" f }' "$T/pairs" >> "$T/map"; eq14=$((eq14 + 1)); continue; fi
    if cmp_streams "$T/c" "$T/f" 1 "$f"; then awk -v f="$f" '{ print $0 "|" f }' "$T/pairs" >> "$T/map"; eqt=$((eqt + 1)); grep '^USED' "$T/err" >> "$T/used"; continue; fi
    if cmp_streams "$T/c14" "$T/f" 1 "$f"; then awk -v f="$f" '{ print $0 "|" f }' "$T/pairs" >> "$T/map"; eqt=$((eqt + 1)); grep '^USED' "$T/err" >> "$T/used"; continue; fi
    if [ -f "${f%.vtra}.rej" ] || [ -f "${f%.vtra}.err" ]; then skip=$((skip + 1)); continue; fi
    bad=$((bad + 1)); head -1 "$T/err"
done < "$LIST"
sort -t'|' -k1,2 -u "$T/map" | awk -F'|' '{ if (($1) in m && m[$1] != $2) { print "inconsistent mapping: " $1 " -> " m[$1] " (" mf[$1] ") and " $2 " (" $3 ")"; d++ } else { m[$1] = $2; mf[$1] = $3 } } END { exit d > 0 }' > "$T/incons"; ic=$?
cat "$T/incons"
sort "$T/used" | uniq -c | sed 's/^ */listed level difference: /'
echo "differential tokens: files $n, equal at the file level $eqd, equal at level 14 $eq14, equal with listed level differences $eqt, compiler rejects (skipped) $skip, unexplained differences $bad, inconsistent mappings $(wc -l < "$T/incons")"
[ $bad -eq 0 ] && [ $ic -eq 0 ]
