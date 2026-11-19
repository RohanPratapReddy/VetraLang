#!/bin/sh
# run.sh : the gate of the std/core/src modules algo, iterators_algorithms, stl_containers, collections_abc, routines and the stub modules: a few known answer cases per module.
# Builds the bootstrap compiler unless BOOT_COMPILER is set, then runs tests/tools/vtest.sh on this folder with the build script beside it.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
export LC_ALL=C
RUN=$(mktemp -d "${TMPDIR:-/tmp}/stdalgo.XXXXXX") || exit 99
trap 'rm -rf "$RUN"' EXIT
if [ -z "${BOOT_COMPILER:-}" ]; then
    PRIM=$(sh "$VETRA/bootstrap/primitive/build.sh" release "$RUN/prim") || { echo "run.sh: primitive build failed"; exit 1; }
    "$PRIM" "$VETRA/bootstrap/src/bootstrap_compiler.vtra" -o "$RUN/boot" --arena-mb 64 || { echo "run.sh: compiler build failed"; exit 1; }
    BOOT_COMPILER=$RUN/boot
fi
export BOOT_COMPILER
export VTEST_PATH_A="sh $HERE/build_unit.sh"
unset VTEST_PATH_B
[ "$#" -eq 0 ] && { sh "$HERE/selftest.sh" || exit 1; }
exec sh "$VETRA/tests/tools/vtest.sh" "$HERE" "$@"
