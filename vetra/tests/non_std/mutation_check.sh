#!/bin/sh
# mutation_check.sh SUITE [CASE...] : proves the harness notices a wrong expectation for the non_std suite SUITE (net, sys or virt).
# Each chosen case is copied to a temporary folder with its first expectation line corrupted; vtest must report a failure for it.
# Without CASE arguments every case of the suite is mutated. BOOT_COMPILER must name a bootstrap compiler.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../.." && pwd)
SUITE=${1:?usage: mutation_check.sh SUITE [CASE...]}
shift
[ -x "${BOOT_COMPILER:-}" ] || { echo "mutation_check.sh: BOOT_COMPILER is not an executable" >&2; exit 2; }
TMP=$(mktemp -d "${TMPDIR:-/tmp}/nonstdmut.XXXXXX") || exit 99
trap 'rm -rf "$TMP"' EXIT
export VTEST_PATH_A="sh $HERE/$SUITE/build_unit.sh"
unset VTEST_PATH_B
[ "$#" -gt 0 ] || set -- $(cd "$HERE/$SUITE" && ls *.expect | sed 's/\.expect$//')
bad=0
for c in "$@"; do
    rm -rf "$TMP/s"; mkdir "$TMP/s"
    cp "$HERE/$SUITE/$c.vtra" "$HERE/$SUITE/$c.expect" "$TMP/s/"
    [ -f "$HERE/$SUITE/$c.rc" ] && cp "$HERE/$SUITE/$c.rc" "$TMP/s/"
    sed "1s/^./Z/" "$HERE/$SUITE/$c.expect" > "$TMP/s/$c.expect"
    if sh "$VETRA/tests/tools/vtest.sh" "$TMP/s" >/dev/null 2>&1; then echo "MISSED $c"; bad=$((bad + 1)); fi
done
[ "$bad" -eq 0 ] && echo "mutation_check: every mutation caught ($SUITE)"
[ "$bad" -eq 0 ]
