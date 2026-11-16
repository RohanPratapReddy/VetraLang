#!/bin/sh
# build_unit.sh UNIT EXE : compiles one smoke unit of engines/advmath with the bootstrap compiler at language level 1; roots am (engines/advmath), sm (std/math/src), sc and stdlib (std/core/src), tk, sup, bt.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
SR=$VETRA/tests/stdlib/support_runtime
BTC=$(sh "$SR/toolchain.sh") || { echo "build_unit: no compiler" >&2; exit 1; }
CORE=${VT_CORE_ROOT:-$VETRA/std/core/src}
exec env BOOT_COMPILER="$BTC" sh "$(dirname "$0")/../../tools/boot_pk.sh" "$1" -o "$2" --root am="$VETRA/engines/advmath" --root sm="$VETRA/std/math/src" --root sc="$CORE" --root stdlib="$CORE" --root tk="$VETRA/tests/stdlib/support_text" --root sup="$SR" --root bt="$VETRA/bootstrap/lib" --arena-mb "${VT_ARENA_MB:-56}"
