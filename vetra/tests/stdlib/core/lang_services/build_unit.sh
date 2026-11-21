#!/bin/sh
# build_unit.sh UNIT EXE : path A of the language_services suite (native_ffi, windows_services, lang_services, import_system): bootstrap compiler, language level 1.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../../" && pwd)
SR=$VETRA/tests/stdlib/support/runtime
BTC=$(sh "$SR/toolchain.sh") || { echo "build_unit: no compiler" >&2; exit 1; }
exec env BOOT_COMPILER="$BTC" sh "$HERE/../../../tools/boot_vpi.sh" "$1" -o "$2" --root stdlib="$VETRA/std/core" --root sc="$VETRA/std/core" --root sup="$SR" --root bt="$VETRA/platform/vdk/lib" --arena-mb "${VT_ARENA_MB:-64}"
