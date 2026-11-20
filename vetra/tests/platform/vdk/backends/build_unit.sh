#!/bin/sh
# build_unit.sh UNIT EXE : compile one unit of tests/platform/vdk/backends with the roots be (the back end layer), tk (test kit), bt (seed libraries).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
SR=$VETRA/tests/stdlib/support_runtime
BTC=$(sh "$SR/toolchain.sh") || { echo "build_unit: no compiler" >&2; exit 1; }
exec env BOOT_COMPILER="$BTC" sh "$HERE/../../../tools/boot_vpi.sh" "$1" -o "$2" --root be="$VETRA/platform/vdk/backends" --root tk="$VETRA/tests/stdlib/support_text" --root vdk="$VETRA/platform/vdk" --root bt="$VETRA/platform/vdk/lib" --arena-mb "${VT_ARENA_MB:-64}"
