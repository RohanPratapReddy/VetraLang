#!/bin/sh
# run.sh : gate of the gradient stores (every case with an expect file) on the small fixtures, then check_files.sh (metadata oracle, incremental rebuild, crash safe save).
# Builds the bootstrap compiler unless BOOT_COMPILER names a ready one. Extra arguments: case names (then check_files.sh is not run).
# The full catalog check (84.8 MB source, cell by cell against the awk oracle) is run_full.sh.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
export LC_ALL=C
export TMPDIR=${TMPDIR:-/root/.tmp}
if [ -z "${BOOT_COMPILER:-}" ]; then
    BOOT_COMPILER=$(sh "$VETRA/tests/stdlib/support/runtime/toolchain.sh") || { echo "run.sh: no compiler"; exit 1; }
fi
export BOOT_COMPILER
export VTEST_PATH_A="sh $HERE/build_unit.sh"
unset VTEST_PATH_B
sh "$VETRA/tests/tools/vtest.sh" "$HERE" "$@"; rc=$?
if [ "$#" -eq 0 ]; then
    OUT=$(mktemp "$TMPDIR/gscheck.XXXXXX") || exit 99
    sh "$HERE/check_files.sh" > "$OUT" 2>&1; frc=$?
    grep -v '^ok' "$OUT"
    rm -f "$OUT"
    [ "$frc" -eq 0 ] || rc=1
fi
exit $rc
