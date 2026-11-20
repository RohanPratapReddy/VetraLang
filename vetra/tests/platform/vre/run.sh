#!/bin/sh
# run.sh : the runtime library suite (tests/platform/vre): builds the bootstrap compiler from the committed unit and runs every case on path A.
# Environment: BOOT_COMPILER (a ready compiler, skips the build), ARENA_MB.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
export LC_ALL=C
RUN=$(mktemp -d "${TMPDIR:-/tmp}/vresuite.XXXXXX") || exit 99
trap 'rm -rf "$RUN"' EXIT
if [ -z "${BOOT_COMPILER:-}" ]; then
    PRIM=$(sh "$VETRA/platform/vdk/seed/build.sh" release "$RUN/prim") || { echo "run.sh: primitive build failed"; exit 1; }
    "$PRIM" "$VETRA/platform/vdk/compiler/unit/compiler.vtra" -o "$RUN/boot" --arena-mb 64 || { echo "run.sh: compiler build failed"; exit 1; }
    BOOT_COMPILER=$RUN/boot
fi
export BOOT_COMPILER
export VTEST_PATH_A="sh $HERE/build_unit.sh"
unset VTEST_PATH_B
exec sh "$VETRA/tests/tools/vtest.sh" "$HERE" "$@"
