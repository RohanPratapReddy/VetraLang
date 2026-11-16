#!/bin/sh
# run.sh : build the bootstrap compiler, compile check.vtra against std/core, platform/vbf and platform/dcvbf and run it in this folder (the fixtures are read from here).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
export LC_ALL=C
RUN=$(mktemp -d "${TMPDIR:-/tmp}/dcvtest.XXXXXX") || exit 99
trap 'rm -rf "$RUN"' EXIT
if [ -z "${BOOT_COMPILER:-}" ]; then
    PRIM=$(sh "$VETRA/bootstrap/primitive/build.sh" release "$RUN/prim") || { echo "run.sh: primitive build failed"; exit 1; }
    "$PRIM" "$VETRA/bootstrap/src/bootstrap_compiler.vtra" -o "$RUN/boot" --arena-mb 64 || { echo "run.sh: compiler build failed"; exit 1; }
    BOOT_COMPILER=$RUN/boot; export BOOT_COMPILER
fi
sh "$(dirname "$0")/../../tools/boot_pk.sh" "$HERE/check.vtra" -o "$RUN/check" --arena-mb 64 --root sc="$VETRA/std/core/src" --root vbf="$VETRA/platform/vbf/src" --root dcv="$VETRA/platform/dcvbf/src" --root bt="$VETRA/bootstrap/lib" --root tk="$VETRA/tests/stdlib/support_text" || { echo "run.sh: build failed"; exit 1; }
cd "$HERE" && "$RUN/check" < /dev/null || exit 1
sh "$(dirname "$0")/../../tools/boot_pk.sh" "$HERE/check_result.vtra" -o "$RUN/check_result" --arena-mb 64 --root sc="$VETRA/std/core/src" --root vbf="$VETRA/platform/vbf/src" --root dcv="$VETRA/platform/dcvbf/src" --root bt="$VETRA/bootstrap/lib" --root tk="$VETRA/tests/stdlib/support_text" || { echo "run.sh: result build failed"; exit 1; }
"$RUN/check_result" < /dev/null || exit 1
sh "$(dirname "$0")/../../tools/boot_pk.sh" "$HERE/check_fill.vtra" -o "$RUN/check_fill" --arena-mb 64 --root sc="$VETRA/std/core/src" --root vbf="$VETRA/platform/vbf/src" --root dcv="$VETRA/platform/dcvbf/src" --root bt="$VETRA/bootstrap/lib" --root tk="$VETRA/tests/stdlib/support_text" || { echo "run.sh: fill build failed"; exit 1; }
"$RUN/check_fill" < /dev/null
