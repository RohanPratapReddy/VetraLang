#!/bin/sh
# build_unit.sh UNIT OUTPUT : compile one test unit of this suite (path A of vtest.sh); BOOT_COMPILER and ARENA_MB as in support/text/build_unit.sh.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../../" && pwd)
[ "$#" -eq 2 ] || { echo "usage: build_unit.sh UNIT OUTPUT" >&2; exit 2; }
[ -x "${BOOT_COMPILER:-}" ] || { echo "build_unit.sh: BOOT_COMPILER is not an executable" >&2; exit 2; }
exec sh "$HERE/../../../tools/boot_vpi.sh" "$1" -o "$2" --arena-mb "${ARENA_MB:-64}" --root sup="$VETRA/tests/stdlib/support/runtime" --root sc="$VETRA/std/core" --root stdlib="$VETRA/std/core" --root bt="$VETRA/platform/vdk/lib" --root tk="$VETRA/tests/stdlib/support/text"
