#!/bin/sh
# build_unit.sh UNIT OUTPUT : compile one test unit of the py_basics suite (path A of vtest.sh); BOOT_COMPILER and ARENA_MB as in support_text/build_unit.sh.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
[ "$#" -eq 2 ] || { echo "usage: build_unit.sh UNIT OUTPUT" >&2; exit 2; }
[ -x "${BOOT_COMPILER:-}" ] || { echo "build_unit.sh: BOOT_COMPILER is not an executable" >&2; exit 2; }
exec sh "$(dirname "$0")/../../tools/boot_pk.sh" "$1" -o "$2" --arena-mb "${ARENA_MB:-48}" --root sc="$VETRA/std/core/src" --root stdlib="$VETRA/std/core/src" --root bt="$VETRA/bootstrap/lib" --root cr="$VETRA/std/crypto/src" --root tk="$VETRA/tests/stdlib/support_text"
