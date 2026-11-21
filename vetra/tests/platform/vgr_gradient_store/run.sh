#!/bin/sh
# run.sh : gate of the gradient stores (every case with an expect file) on the small fixtures. Builds the bootstrap compiler unless BOOT_COMPILER names a ready one. Extra arguments: case names.
# The full catalog check (84.8 MB source, cell by cell against the awk oracle) is run_full.sh.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
export LC_ALL=C
if [ -z "${BOOT_COMPILER:-}" ]; then
    BOOT_COMPILER=$(sh "$VETRA/tests/stdlib/support/runtime/toolchain.sh") || { echo "run.sh: no compiler"; exit 1; }
fi
export BOOT_COMPILER
export VTEST_PATH_A="sh $HERE/build_unit.sh"
unset VTEST_PATH_B
exec sh "$VETRA/tests/tools/vtest.sh" "$HERE" "$@"
