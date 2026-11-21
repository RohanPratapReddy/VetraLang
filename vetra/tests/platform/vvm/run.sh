#!/bin/sh
# run.sh : the small tests of platform/vvm (launcher_vectors, status_vectors, image_vectors), the compression suite (compression/, built with its own build_unit.sh) with the system zstd tool cross check of the compressing writer (compression/cmp_match_cross.sh, SKIP when the tool is absent), and the verifier rejection through the interpreter engine (reject_via_engine.sh, run when RUN_ENGINE=1). Builds the bootstrap compiler from the committed unit unless BOOT_COMPILER names a ready one.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
export LC_ALL=C
RUN=$(mktemp -d "${TMPDIR:-/tmp}/vvmtest.XXXXXX") || exit 99
trap 'rm -rf "$RUN"' EXIT
trap 'exit 130' INT TERM
if [ -z "${BOOT_COMPILER:-}" ]; then
    PRIM=$(sh "$VETRA/platform/vdk/seed/build.sh" release "$RUN/prim") || { echo "run.sh: primitive build failed"; exit 1; }
    "$PRIM" "$VETRA/platform/vdk/compiler/unit/compiler.vtra" -o "$RUN/boot" --arena-mb 64 || { echo "run.sh: compiler build failed"; exit 1; }
    BOOT_COMPILER=$RUN/boot
fi
export BOOT_COMPILER
export VTEST_PATH_A="sh $HERE/build_unit.sh"
unset VTEST_PATH_B
sh "$VETRA/tests/tools/vtest.sh" "$HERE"
rc=$?
VTEST_PATH_A="sh $HERE/compression/build_unit.sh" sh "$VETRA/tests/tools/vtest.sh" "$HERE/compression" || rc=1
sh "$HERE/compression/cmp_match_cross.sh" || rc=1
if [ "${RUN_ENGINE:-0}" = 1 ]; then
    sh "$HERE/reject_via_engine.sh" || rc=1
fi
exit $rc
