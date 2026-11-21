#!/bin/sh
# run.sh : gate of the misc_modules modules (topological sorter, sched, contextvars, config_readers, html_entities, bit_fields, application_dirs, identifiers, charts and the decision stubs): a few known answer cases each.
# Builds the bootstrap compiler unless BOOT_COMPILER is set, then runs tests/tools/vtest.sh on this folder with the build script beside it.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../../" && pwd)
export LC_ALL=C
RUN=$(mktemp -d "${TMPDIR:-/tmp}/stdpcm.XXXXXX") || exit 99
trap 'rm -rf "$RUN"' EXIT
if [ -z "${BOOT_COMPILER:-}" ]; then
    PRIM=$(sh "$VETRA/platform/vdk/seed/build.sh" release "$RUN/prim") || { echo "run.sh: primitive build failed"; exit 1; }
    "$PRIM" "$VETRA/platform/vdk/compiler/unit/compiler.vtra" -o "$RUN/boot" --arena-mb 64 || { echo "run.sh: compiler build failed"; exit 1; }
    BOOT_COMPILER=$RUN/boot
fi
export BOOT_COMPILER
export VTEST_PATH_A="sh $HERE/build_unit.sh"
export VTEST_NESTED=1
unset VTEST_PATH_B
exec sh "$VETRA/tests/tools/vtest.sh" "$HERE" "$@"
