#!/bin/sh
# run.sh [--selftest] : the gate of std/core/compress.vtra.
#   default     contract of the document (contract.table, doc exports), gen.sh --check (expectations against the host tools), the unit cases on path A,
#               crosscheck.sh (our encoders against the host decoders), the doc census
#   --selftest  wrong expectations, library mutations (mutation.table) and the census check must fail or pass as stated
# Environment: BOOT_COMPILER (a ready bootstrap compiler, otherwise one is built), ARENA_MB.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../../" && pwd)
GATE=$VETRA/tests/stdlib/support/runtime
export LC_ALL=C
SELF=; [ "${1:-}" = "--selftest" ] && SELF=1
RUN=$(mktemp -d "${TMPDIR:-/tmp}/compressrun.XXXXXX") || exit 99
trap 'rm -rf "$RUN"' EXIT
trap 'exit 130' INT TERM
if [ -z "${BOOT_COMPILER:-}" ]; then
    PRIM=$(sh "$VETRA/platform/vdk/seed/build.sh" release "$RUN/prim") || { echo "compress run.sh: primitive build failed"; exit 1; }
    "$PRIM" "$VETRA/platform/vdk/compiler/unit/compiler.vtra" -o "$RUN/boot" --arena-mb 64 || { echo "compress run.sh: compiler build failed"; exit 1; }
    BOOT_COMPILER=$RUN/boot
fi
export BOOT_COMPILER
export VTEST_PATH_A="sh $HERE/build_unit.sh"
unset VTEST_PATH_B
rc=0
if [ -n "$SELF" ]; then
    sh "$HERE/selftest.sh" || rc=1
    exit $rc
fi
sh "$GATE/contract.sh" compress std-compress-library "$HERE/contract.table" || rc=1
sh "$HERE/gen.sh" --check || rc=1
sh "$VETRA/tests/tools/vtest.sh" "$HERE" || rc=1
sh "$HERE/crosscheck.sh" || rc=1
sh "$HERE/xz_filters.sh" || rc=1
sh "$HERE/bz_random.sh" || rc=1
sh "$HERE/bz_table.sh" || rc=1
sh "$HERE/doc_census.sh" || rc=1
[ $rc -eq 0 ] && echo "compress: all layers passed" || echo "compress: FAILURES"
exit $rc
