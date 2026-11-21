#!/bin/sh
# gen_negative.sh PARSER SEED_DIR [COUNT] : regenerate the mutation negative cases negative/mut_NNNN.vtra with .expect (the first diagnostic: "err COUNT LINE message").
# Deterministic: fixed seeds, small seed units (under 1500 bytes), the kinds of mutate.awk that keep files small. Only mutants that the parser rejects are kept, and only when the
# diagnostic line lies inside the file; the expectation pins the message and line so a later change in either shows up in corpus.sh.
PF=$1; SEEDS=$2; COUNT=${3:-520}
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
rm -f "$HERE"/negative/mut_*.vtra "$HERE"/negative/mut_*.expect
KINDS="delete_char duplicate_char swap_chars stray_byte delete_delimiter extra_delimiter truncate unterminated_string unterminated_comment nul_byte invalid_utf8 bad_literal delete_line duplicate_line swap_lines"
NK=$(echo $KINDS | wc -w)
for f in "$SEEDS"/*.vtra; do [ "$(wc -c < "$f")" -lt 1500 ] && echo "$f"; done | head -300 > "${TMPDIR:-/tmp}/gen_neg.seeds.$$"
NS=$(wc -l < "${TMPDIR:-/tmp}/gen_neg.seeds.$$"); made=0; i=0
while [ $made -lt "$COUNT" ] && [ $i -lt $((COUNT * 6)) ]; do
    i=$((i + 1))
    f=$(sed -n "$(( (i * 13) % NS + 1 ))p" "${TMPDIR:-/tmp}/gen_neg.seeds.$$")
    k=$(echo $KINDS | cut -d' ' -f$(( i % NK + 1 )))
    out=$(awk -v n=$((made)) -v h="$HERE" 'BEGIN { s = ""; for (k = 0; k < 4; k++) { s = sprintf("%c", 97 + n % 26) s; n = int(n / 26) } print h "/negative/mut_" s }')
    gawk -v kind="$k" -v seed=$((i * 17 + 3)) -f "$HERE/mutate.awk" "$f" > "$out.vtra"
    lines=$(awk 'END {print NR + 1}' "$out.vtra")
    r=$(timeout 10 "$PF" < "$out.vtra" 2>/dev/null | head -1 | sed 's/ at .*$//')
    l=$(echo "$r" | awk '{print $3}')
    case $r in
        "err "*) if [ -n "$l" ] && [ "$l" -ge 1 ] && [ "$l" -le "$lines" ]; then echo "$r" > "$out.expect"; made=$((made + 1)); else rm -f "$out.vtra"; fi;;
        *) rm -f "$out.vtra";;
    esac
done
rm -f "${TMPDIR:-/tmp}/gen_neg.seeds.$$"
echo "negative cases generated: $made"
