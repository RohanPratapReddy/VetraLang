#!/bin/sh
# mutation_check.sh CASE... : proves the suite can fail; each named case is run with a deliberately wrong expectation and with a mutated source (every equality in the checks flipped) and the harness must report a failure for both. Environment: BOOT_COMPILER.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
export LC_ALL=C
[ -x "${BOOT_COMPILER:-}" ] || { echo "mutation_check.sh: BOOT_COMPILER is not an executable" >&2; exit 2; }
T=$(mktemp -d "${TMPDIR:-/tmp}/mutchk.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
export VTEST_PATH_A="sh $HERE/build_unit.sh"; unset VTEST_PATH_B
rc=0
for c in "$@"; do
    mkdir "$T/w"
    cp "$HERE/$c.vtra" "$T/w/$c.vtra"; sed '1s/^ok /bad /' "$HERE/$c.expect" > "$T/w/$c.expect"
    sh "$VETRA/tests/tools/vtest.sh" "$T/w" "$c" > "$T/out" 2>&1 && { echo "FAIL $c: wrong expectation passed"; rc=1; }
    cp "$HERE/$c.expect" "$T/w/$c.expect"
    sed '/tk_check/s/ == / != /g' "$HERE/$c.vtra" > "$T/w/$c.vtra"
    sh "$VETRA/tests/tools/vtest.sh" "$T/w" "$c" > "$T/out" 2>&1 && { echo "FAIL $c: mutated source passed"; rc=1; }
    rm -rf "$T/w"
done
[ "$rc" -eq 0 ] && echo "mutation_check: ok"
exit $rc
