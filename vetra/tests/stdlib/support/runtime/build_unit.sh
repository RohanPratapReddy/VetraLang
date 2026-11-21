#!/bin/sh
# build_unit.sh UNIT EXE : execution path A of the stdlib suites. Compiles UNIT with the bootstrap compiler at language level 1 (all rungs),
# with the roots stdlib (the std/core sources), sup (this folder) and bt (the seed libraries of the bootstrap compiler).
# Environment: VT_ARENA_MB (default 56), VETRA_BTC (see toolchain.sh).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
BTC=$(sh "$HERE/toolchain.sh") || { echo "build_unit: no compiler" >&2; exit 1; }
exec env BOOT_COMPILER="$BTC" sh "$HERE/../../../tools/boot_vpi.sh" "$1" -o "$2" --lang "${VT_LANG:-1}" --root stdlib="${VT_STDLIB_ROOT:-$VETRA/std/core}" --root sup="$HERE" --root sc="$VETRA/std/core" --root tk="$HERE/../../support/text" --root bt="$VETRA/platform/vdk/lib" --arena-mb "${VT_ARENA_MB:-56}"
