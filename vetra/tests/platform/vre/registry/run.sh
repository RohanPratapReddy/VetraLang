#!/bin/sh
# run.sh : the error registry suite (tests/platform/vre/registry): the unit cases on path A (vtest.sh), then the shell cases that need the tools:
# oracle_check.sh (row bytes against an awk oracle), extractor_cases.sh (the extractor on throwaway trees), checker_cases.sh (mutations of a throwaway
# tree against the checker). Environment: BOOT_COMPILER (a ready compiler, skips the build), ARENA_MB.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
export LC_ALL=C
RUN=$(mktemp -d "${TMPDIR:-/tmp}/regsuite.XXXXXX") || exit 99
trap 'rm -rf "$RUN"' EXIT
if [ -z "${BOOT_COMPILER:-}" ]; then
    PRIM=$(sh "$VETRA/platform/vdk/seed/build.sh" release "$RUN/prim") || { echo "run.sh: primitive build failed"; exit 1; }
    "$PRIM" "$VETRA/platform/vdk/compiler/unit/compiler.vtra" -o "$RUN/boot" --arena-mb 64 || { echo "run.sh: compiler build failed"; exit 1; }
    BOOT_COMPILER=$RUN/boot
fi
export BOOT_COMPILER
export VTEST_PATH_A="sh $HERE/build_unit.sh"
unset VTEST_PATH_B
sh "$VETRA/tests/tools/vtest.sh" "$HERE" "$@" || exit 1
[ "$#" -eq 0 ] || exit 0
# one registry tool for the shell cases
sh "$VETRA/tests/tools/boot_vpi.sh" "$VETRA/platform/vre/registry/tools/registry_tool.vtra" -o "$RUN/registry_tool" --arena-mb 64 --root sc="$VETRA/std/core" --root bt="$VETRA/platform/vdk/lib" --root vr="$VETRA/platform/vre" || { echo "run.sh: tool build failed"; exit 1; }
export REGISTRY_TOOL=$RUN/registry_tool
rc=0
for c in oracle_check extractor_cases checker_cases; do
    sh "$HERE/$c.sh" || { echo "run.sh: $c failed"; rc=1; }
done
[ "$rc" -eq 0 ] && echo "registry suite: ok"
exit $rc
