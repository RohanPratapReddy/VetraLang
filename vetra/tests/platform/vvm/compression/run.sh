#!/bin/sh
# run.sh : gate of this suite (every case with an expect file). Builds the bootstrap compiler from the committed unit unless BOOT_COMPILER names a ready one. Extra argument: case names. RUN_MUTATION=1 also runs mutation.sh.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
export LC_ALL=C
if [ -z "${BOOT_COMPILER:-}" ]; then
    BOOT_COMPILER=$(sh "$VETRA/tests/stdlib/support/runtime/toolchain.sh") || { echo "run.sh: no compiler"; exit 1; }
fi
export BOOT_COMPILER
export VTEST_PATH_A="sh $HERE/build_unit.sh"
unset VTEST_PATH_B
sh "$VETRA/tests/tools/vtest.sh" "$HERE" "$@"
rc=$?
# package suites (own run.sh each; only when no case names were given)
if [ "$#" -eq 0 ]; then
    command -v git > /dev/null 2>&1 && { sh "$HERE/cmp_zlib_cross.sh" || rc=1; }
    for sub in media_predict wide_units harness; do
        [ -f "$HERE/$sub/run.sh" ] && { sh "$HERE/$sub/run.sh" || rc=1; }
    done
fi
if [ "${RUN_MUTATION:-0}" = 1 ] && [ -f "$HERE/mutation.sh" ]; then sh "$HERE/mutation.sh" || rc=1; fi
exit $rc
