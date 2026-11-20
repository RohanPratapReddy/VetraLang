#!/bin/sh
# run.sh : smoke test of the cli_handlers package (handlers_vectors). Builds the bootstrap compiler unless BOOT_COMPILER names one.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
export LC_ALL=C
RUN=$(mktemp -d "${TMPDIR:-/tmp}/clihandlers.XXXXXX") || exit 99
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
