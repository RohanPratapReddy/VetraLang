#!/bin/sh
# build_unit.sh UNIT OUTPUT : compile one test unit of this suite with the bootstrap compiler (BOOT_COMPILER) against the std core, the seed libraries, the test kit and the vvm modules (roots sc, bt, tk, vvm, cr).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../../.." && pwd)
[ "$#" -eq 2 ] || { echo "usage: build_unit.sh UNIT OUTPUT" >&2; exit 2; }
[ -x "${BOOT_COMPILER:-}" ] || { echo "build_unit.sh: BOOT_COMPILER is not an executable" >&2; exit 2; }
exec sh "$VETRA/tests/tools/boot_vpi.sh" "$1" -o "$2" --arena-mb "${ARENA_MB:-64}" --root sc="$VETRA/std/core" --root bt="$VETRA/platform/vdk/lib" --root tk="$VETRA/tests/stdlib/support/text" --root vvm="$VETRA/platform/vvm" --root cr="$VETRA/std/crypto" --root ex="$HERE"
