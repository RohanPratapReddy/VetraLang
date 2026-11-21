#!/bin/sh
# build_unit.sh UNIT OUTPUT : compile one test unit of tests/platform/vvm/jit with the bootstrap compiler against the JIT package, the backends, the VBF
# packages and the test kit.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
[ "$#" -eq 2 ] || { echo "usage: build_unit.sh UNIT OUTPUT" >&2; exit 2; }
SR=$VETRA/tests/stdlib/support/runtime
BTC=$(sh "$SR/toolchain.sh") || { echo "build_unit: no compiler" >&2; exit 1; }
exec env BOOT_COMPILER="$BTC" sh "$HERE/../../../tools/boot_vpi.sh" "$1" -o "$2" --root jt="$HERE" --root vvm="$VETRA/platform/vvm" --root be="$VETRA/platform/vdk/backends" --root vbf="$VETRA/platform/vbf" --root sc="$VETRA/std/core" --root tk="$VETRA/tests/stdlib/support/text" --root vdk="$VETRA/platform/vdk" --root bt="$VETRA/platform/vdk/lib" --arena-mb "${VT_ARENA_MB:-64}"
