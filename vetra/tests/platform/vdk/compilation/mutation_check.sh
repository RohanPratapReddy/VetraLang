#!/bin/sh
# mutation_check.sh : prove the suite detects a wrong expectation. Copies the suite to a temp folder, corrupts the first line of one expect file, and asserts vtest.sh then fails on that case; the untouched copy must pass.
# Needs BOOT_COMPILER (as run.sh). Usage: sh mutation_check.sh [case]   (default: first case)
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
export LC_ALL=C
CASE=${1:-$(ls "$HERE" | sed -n 's/\.expect$//p' | sed -n '1p')}
T=$(mktemp -d "${TMPDIR:-/tmp}/mutchk.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
[ -x "${BOOT_COMPILER:-}" ] || { echo "mutation_check: BOOT_COMPILER is not an executable" >&2; exit 2; }
mkdir -p "$T/suite" || exit 99
cp "$HERE"/*.vtra "$HERE"/*.expect "$T/suite/" || exit 99
export VTEST_PATH_A="sh $HERE/build_unit.sh"
unset VTEST_PATH_B
sh "$VETRA/tests/tools/vtest.sh" "$T/suite" "$CASE" > "$T/clean.out" 2>&1 || { echo "mutation_check: untouched case $CASE should pass"; cat "$T/clean.out"; exit 1; }
{ echo "mutated expectation"; sed '1d' "$T/suite/$CASE.expect"; } > "$T/mut" && mv "$T/mut" "$T/suite/$CASE.expect"
if sh "$VETRA/tests/tools/vtest.sh" "$T/suite" "$CASE" > "$T/mut.out" 2>&1; then echo "mutation_check: FAILED to detect a corrupted expectation in $CASE"; exit 1; fi
echo "mutation_check: ok ($CASE)"
