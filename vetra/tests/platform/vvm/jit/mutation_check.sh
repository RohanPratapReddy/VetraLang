#!/bin/sh
# mutation_check.sh : prove the suite detects defects. Part one corrupts the first line of one expect file. Part two applies each row of
# mutation_rows.table (FILE|SED_EXPRESSION|CASE: a one-line edit of a JIT source) to a scratch copy of the package and asserts that the named case then fails
# (the untouched package must pass). Usage: sh mutation_check.sh [case]   (default: all rows)
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
export LC_ALL=C
T=$(mktemp -d "${TMPDIR:-/tmp}/jitmut.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
export VTEST_PATH_A="sh $HERE/build_unit.sh"
unset VTEST_PATH_B
mkdir -p "$T/suite" && cp "$HERE"/*.vtra "$HERE"/*.expect "$T/suite/" || exit 99
sh "$VETRA/tests/tools/vtest.sh" "$T/suite" jit_hot_path > "$T/clean.out" 2>&1 || { echo "mutation_check: untouched case should pass"; cat "$T/clean.out"; exit 1; }
{ echo "mutated expectation"; sed '1d' "$T/suite/jit_hot_path.expect"; } > "$T/mut" && mv "$T/mut" "$T/suite/jit_hot_path.expect"
if sh "$VETRA/tests/tools/vtest.sh" "$T/suite" jit_hot_path > "$T/m.out" 2>&1; then echo "mutation_check: FAILED to detect a corrupted expectation"; exit 1; fi
echo "mutation_check: expectation row ok"
rc=0
while IFS='|' read -r file expr case; do
    case $file in ''|'#'*) continue ;; esac
    [ -z "${1:-}" ] || [ "$1" = "$case" ] || continue
    rm -rf "$T/v"; mkdir -p "$T/v/platform" "$T/v/tests" || exit 99
    cp -R "$VETRA/platform/vvm" "$VETRA/platform/vdk" "$VETRA/platform/vbf" "$T/v/platform/" 2>/dev/null
    mkdir -p "$T/v/std" "$T/v/tests/platform/vvm" "$T/v/tests/stdlib" "$T/v/tests/tools"
    cp -R "$VETRA/std/core" "$T/v/std/"; cp -R "$VETRA/tests/stdlib/support/text" "$VETRA/tests/stdlib/support/runtime" "$T/v/tests/stdlib/"
    cp -R "$HERE" "$T/v/tests/platform/vvm/jit"; cp "$VETRA"/tests/tools/* "$T/v/tests/tools/" 2>/dev/null
    sed -i "$expr" "$T/v/platform/vvm/jit/$file"
    if cmp -s "$T/v/platform/vvm/jit/$file" "$VETRA/platform/vvm/jit/$file"; then echo "mutation_check: row did not change $file ($expr)"; rc=1; continue; fi
    if VETRA_BTC=$(sh "$VETRA/tests/stdlib/support/runtime/toolchain.sh") timeout 120 sh "$T/v/tests/platform/vvm/jit/run.sh" "$case" > "$T/row.out" 2>&1; then echo "mutation_check: FAILED to detect '$expr' in $file (case $case)"; rc=1; else echo "mutation_check: row ok ($file, $case)"; fi
done < "$HERE/mutation_rows.table"
exit $rc
