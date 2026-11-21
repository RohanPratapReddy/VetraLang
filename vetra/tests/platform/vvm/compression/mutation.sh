#!/bin/sh
# mutation.sh : proves this suite can fail: each case runs with a deliberately wrong expectation and with a mutated source (every equality inside tk_check flipped); the harness must report a failure for both. Environment: BOOT_COMPILER.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
export LC_ALL=C
[ -x "${BOOT_COMPILER:-}" ] || { echo "mutation.sh: BOOT_COMPILER is not an executable" >&2; exit 2; }
T=$(mktemp -d "${TMPDIR:-/tmp}/mutchk.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
export VTEST_PATH_A="sh $HERE/build_unit.sh"; unset VTEST_PATH_B
rc=0
for c in cmp_vectors cmp_pack_more cmp_entropy cmp_views_succinct cmp_limits cmp_extension cmp_text_soa cmp_succinct cmp_services cmp_soft_float cmp_quant cmp_neural cmp_columnar cmp_weights cmp_parscan cmp_match_encoder cmp_dictionary cmp_store_image cmp_balanced_parens cmp_float_level cmp_neural_filters cmp_neural_predictor cmp_kv_window ; do
    mkdir "$T/w"
    awk 'BEGIN{d=0} /^ok /&&!d{sub(/^ok /,"bad ");d=1} {print}' "$HERE/$c.expect" > "$T/w/$c.expect"
    sh "$VETRA/tests/tools/vtest.sh" "$T/w" "$c" > "$T/out" 2>&1 && { echo "FAIL $c: wrong expectation passed"; rc=1; }
    cp "$HERE/$c.expect" "$T/w/$c.expect"
    sed '/tk_check/s/ == / != /g' "$HERE/$c.vtra" > "$T/w/$c.vtra"
    sh "$VETRA/tests/tools/vtest.sh" "$T/w" "$c" > "$T/out" 2>&1 && { echo "FAIL $c: mutated source passed"; rc=1; }
    rm -rf "$T/w"
done
[ "$rc" -eq 0 ] && echo "mutation: ok"
exit $rc
