#!/bin/sh
# build_unit.sh UNIT EXE : execution path A of the clib suite. Compiles UNIT with the bootstrap compiler at language level 1 with the roots stdlib and sc
# (std/core/src), sup (tests/stdlib/support_runtime), ck (this folder: clibkit.vtra) and bt (the seed libraries).
# Environment: VT_CORE_ROOT (an alternative copy of std/core/src, used by the mutation checks), VT_ARENA_MB (default 64), VETRA_BTC (a ready compiler).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
SR=$VETRA/tests/stdlib/support_runtime
BTC=$(sh "$SR/toolchain.sh") || { echo "build_unit: no compiler" >&2; exit 1; }
CORE=${VT_CORE_ROOT:-$VETRA/std/core/src}
exec env BOOT_COMPILER="$BTC" sh "$(dirname "$0")/../../tools/boot_pk.sh" "$1" -o "$2" --root stdlib="$CORE" --root sc="$CORE" --root sup="$SR" --root ck="$HERE" --root bt="$VETRA/bootstrap/lib" --arena-mb "${VT_ARENA_MB:-64}"
