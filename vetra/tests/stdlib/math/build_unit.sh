#!/bin/sh
# build_unit.sh UNIT EXE : execution path A of the math suite. Compiles UNIT with the bootstrap compiler at language level 1 with the roots
# sm (std/math/src), sc and stdlib (std/core/src), tk (the test kit of tests/stdlib/support_text), sup (tests/stdlib/support_runtime) and bt (the seed libraries).
# Environment: VT_MATH_ROOT (an alternative copy of std/math/src, used by the mutation checks), VT_CORE_ROOT (likewise for std/core/src), VT_ARENA_MB (default 56),
# VETRA_BTC (a ready compiler, see tests/stdlib/support_runtime/toolchain.sh).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
SR=$VETRA/tests/stdlib/support_runtime
BTC=$(sh "$SR/toolchain.sh") || { echo "build_unit: no compiler" >&2; exit 1; }
CORE=${VT_CORE_ROOT:-$VETRA/std/core/src}
exec env BOOT_COMPILER="$BTC" sh "$(dirname "$0")/../../tools/boot_pk.sh" "$1" -o "$2" --root sm="${VT_MATH_ROOT:-$VETRA/std/math/src}" --root sc="$CORE" --root stdlib="$CORE" --root tk="$VETRA/tests/stdlib/support_text" --root sup="$SR" --root bt="$VETRA/bootstrap/lib" --arena-mb "${VT_ARENA_MB:-56}"
