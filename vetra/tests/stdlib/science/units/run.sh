#!/bin/sh
# run.sh : the gate of std/science/units: known answer cases per module (nested folders base and table), plus the table cross-checks.
# Builds the bootstrap compiler unless BOOT_COMPILER is set, then runs tests/tools/vtest.sh on this folder with the build script beside it.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../../" && pwd)
export LC_ALL=C
RUN=$(mktemp -d "${TMPDIR:-/tmp}/stdunits.XXXXXX") || exit 99
trap 'rm -rf "$RUN"' EXIT
if [ -z "${BOOT_COMPILER:-}" ]; then
    PRIM=$(sh "$VETRA/platform/vdk/seed/build.sh" release "$RUN/prim") || { echo "run.sh: primitive build failed"; exit 1; }
    "$PRIM" "$VETRA/platform/vdk/compiler/unit/compiler.vtra" -o "$RUN/boot" --arena-mb 64 || { echo "run.sh: compiler build failed"; exit 1; }
    BOOT_COMPILER=$RUN/boot
fi
export BOOT_COMPILER
export VTEST_PATH_A="sh $HERE/build_unit.sh"
unset VTEST_PATH_B
export VTEST_NESTED=1
G=$VETRA/std/science/units/table
B=$(cat "$G"/units.table "$G"/lookup.vtra "$G"/named.vtra "$G"/reserved.vtra | cksum)
sh "$G/gen_table.sh" > /dev/null || exit 1
[ "$B" = "$(cat "$G"/units.table "$G"/lookup.vtra "$G"/named.vtra "$G"/reserved.vtra | cksum)" ] || { echo "run.sh: the generated unit tables were stale (regenerated)"; exit 1; }
sh "$VETRA/std/science/units/table/check_table.sh" || exit 1
exec sh "$VETRA/tests/tools/vtest.sh" "$HERE" "$@"
