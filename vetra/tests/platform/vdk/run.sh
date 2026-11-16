#!/bin/sh
# run.sh : the small tests of platform/vdk/src (layout, catalog, pipeline, linktools, workflow and status vectors). Builds the bootstrap compiler from the committed unit unless BOOT_COMPILER names a ready one. Path A only.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
export LC_ALL=C
RUN=$(mktemp -d "${TMPDIR:-/tmp}/vdktest.XXXXXX") || exit 99
trap 'rm -rf "$RUN"' EXIT
trap 'exit 130' INT TERM
if [ -z "${BOOT_COMPILER:-}" ]; then
    PRIM=$(sh "$VETRA/bootstrap/primitive/build.sh" release "$RUN/prim") || { echo "run.sh: primitive build failed"; exit 1; }
    "$PRIM" "$VETRA/bootstrap/src/bootstrap_compiler.vtra" -o "$RUN/boot" --arena-mb 24 || { echo "run.sh: compiler build failed"; exit 1; }
    BOOT_COMPILER=$RUN/boot
fi
export BOOT_COMPILER
export VTEST_PATH_A="sh $HERE/build_unit.sh"
unset VTEST_PATH_B
sh "$VETRA/tests/tools/vtest.sh" "$HERE"
