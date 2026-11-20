#!/bin/sh
# gen_rules.sh : generate rules_data.vtra from rules.table (tab separated: op family arity class d0 d1 d2 note; '-' is empty). With -c the generated text is compared with the
# file in the folder and the exit status is 1 when they differ (check_rules.sh).
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
OUT=$(mktemp "${TMPDIR:-/tmp}/gradrules.XXXXXX") || exit 99
trap 'rm -f "$OUT"' EXIT
{
    echo '$lang: 1;'
    echo '$import: ./store;'
    echo '# rules_data.vtra : GENERATED from rules.table by gen_rules.sh (do not edit): one vbf_gr_def call per derivative rule row.'
    echo '$fn:"vbf_gr_data"() {'
    awk -F'\t' '/^#/ || NF < 8 { next } { printf "    vbf_gr_def(\"%s\", \"%s\", %s, \"%s\", \"%s\", \"%s\", \"%s\", \"%s\");\n", $1, $2, $3, $4, $5, $6, $7, $8 }' "$HERE/rules.table"
    echo '    $ret;'
    echo '}'
} > "$OUT"
if [ "${1:-}" = "-c" ]; then cmp -s "$OUT" "$HERE/rules_data.vtra" || { echo "gen_rules: rules_data.vtra is stale"; exit 1; }; echo "gen_rules: current"; exit 0; fi
cp "$OUT" "$HERE/rules_data.vtra"
