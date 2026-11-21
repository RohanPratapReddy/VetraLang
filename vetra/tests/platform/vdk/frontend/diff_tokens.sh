#!/bin/sh
# diff_tokens.sh TOKENS_BINARY BOOT_COMPILER FILE_LIST : differential token test against the L1 compiler lexer (--dump-tokens). For every file the compiler lexes without a
# lexical or grammar error, the two streams must have the same token count and the same line per token, and the pairing (front end kind and text) -> (compiler token name) must be a
# function: one front end spelling never maps to two compiler names (identifiers, numbers and strings map by class). Prints counts and every difference.
TF=$1; BC=$2; LIST=$3
T=$(mktemp -d "${TMPDIR:-/tmp}/fediff.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
export LC_ALL=C
n=0; ok=0; skip=0; bad=0; : > "$T/map"
while read -r f; do
    n=$((n + 1))
    timeout 20 "$BC" "$f" -o "$T/out" --no-emit --dump-tokens > "$T/c" 2>/dev/null
    if grep -q 'ERR_BOOT\|^ERR' "$T/c" || [ ! -s "$T/c" ]; then skip=$((skip + 1)); continue; fi
    "$TF" < "$f" > "$T/f" 2>/dev/null
    awk -v file="$f" 'NR == FNR { if ($1 == "EOF") next; nc++; name[nc] = $1; line[nc] = $2; next }
        { kind = $1; ln = $2; t = $0; sub(/^[0-9]+ [0-9]+ /, "", t); i = FNR
          if (i > nc) { print file ": front end has more tokens (" FNR ")"  > "/dev/stderr"; bad = 1; exit }
          if (line[i] != ln) { print file ": token " i " line " ln " versus " line[i] > "/dev/stderr"; bad = 1; exit }
          key = (kind == 1 ? "IDENT" : kind == 2 ? "INT" : kind == 3 ? "FLOAT" : kind == 4 ? "STR" : kind == 5 ? "CHAR" : kind + ":" t)
          print key "|" name[i] }
        END { if (FNR < nc && !bad) { print file ": compiler has more tokens (" nc " versus " FNR ")" > "/dev/stderr"; bad = 1 } exit bad }' "$T/c" "$T/f" > "$T/pairs" 2> "$T/err"
    rc=$?
    if [ $rc -ne 0 ]; then bad=$((bad + 1)); head -1 "$T/err"; continue; fi
    cat "$T/pairs" >> "$T/map"; ok=$((ok + 1))
done < "$LIST"
sort -u "$T/map" | awk -F'|' '{ if (($1) in m && m[$1] != $2) { print "inconsistent mapping: " $1 " -> " m[$1] " and " $2; d++ } else m[$1] = $2 } END { exit d > 0 }' > "$T/incons"; ic=$?
cat "$T/incons"
echo "differential tokens: files $n, equal $ok, compiler rejects (skipped) $skip, different $bad, inconsistent mappings $(wc -l < "$T/incons")"
[ $bad -eq 0 ] && [ $ic -eq 0 ]
