#!/bin/sh
# mutation_check.sh [CASE...] : proves the harness notices a wrong expectation in this suite. Each chosen case is copied to a temporary folder with
# the first character of its expectation corrupted; vtest must report a failure for it. Without arguments every rigorous case is mutated.
# BOOT_COMPILER must name a bootstrap compiler.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
[ -x "${BOOT_COMPILER:-}" ] || { echo "mutation_check.sh: BOOT_COMPILER is not an executable" >&2; exit 2; }
TMP=$(mktemp -d "${TMPDIR:-/tmp}/mutcheck.XXXXXX") || exit 99
trap 'rm -rf "$TMP"' EXIT
export VTEST_PATH_A="sh $HERE/build_unit.sh"
unset VTEST_PATH_B
[ "$#" -gt 0 ] || set -- $(cd "$HERE" && find rigorous -name "*.expect" | LC_ALL=C sort | sed "s/\.expect$//")
bad=0
for c in "$@"; do
    rm -rf "$TMP/s"; mkdir "$TMP/s"
    mkdir -p "$TMP/s/$(dirname "$c")"; cp "$HERE/$c.vtra" "$TMP/s/$c.vtra"
    [ -f "$HERE/$c.rc" ] && cp "$HERE/$c.rc" "$TMP/s/$c.rc"
    sed "1s/^./Z/;1s/^$/Z/" "$HERE/$c.expect" > "$TMP/s/$c.expect"
    if VTEST_NESTED=1 sh "$VETRA/tests/tools/vtest.sh" "$TMP/s" >/dev/null 2>&1; then echo "MISSED $c"; bad=$((bad + 1)); fi
done
[ "$bad" -eq 0 ] && echo "mutation_check: every mutation caught"
[ "$bad" -eq 0 ]
