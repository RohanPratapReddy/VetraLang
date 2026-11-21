#!/bin/sh
# build_unit.sh UNIT OUTPUT : compile one test unit of the streams and string_methods suites against the std/core sources (path A of vtest.sh).
# The roots: sc and stdlib (both the std/core sources), bt (seed libraries), tk (the text test kit). Environment: ARENA_MB (default 56).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../../" && pwd)
[ "$#" -eq 2 ] || { echo "usage: build_unit.sh UNIT OUTPUT" >&2; exit 2; }
BTC=${BOOT_COMPILER:-$(sh "$VETRA/tests/stdlib/support/runtime/toolchain.sh")} || { echo "build_unit: no compiler" >&2; exit 1; }
exec env BOOT_COMPILER="$BTC" sh "$HERE/../../../tools/boot_vpi.sh" "$1" -o "$2" --arena-mb "${ARENA_MB:-56}" --root sc="${VT_STDLIB_ROOT:-$VETRA/std/core}" --root stdlib="${VT_STDLIB_ROOT:-$VETRA/std/core}" --root bt="$VETRA/platform/vdk/lib" --root tk="$VETRA/tests/stdlib/support/text" --root cr="$VETRA/std/crypto"
