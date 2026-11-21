#!/bin/sh
# build_unit.sh : compile one test unit with the bootstrap compiler against the std/core sources (path A of vtest.sh).
# Usage: sh build_unit.sh UNIT OUTPUT        Environment: BOOT_COMPILER (the bootstrap compiler executable, required), ARENA_MB (default 48),
# VT_STDLIB_ROOT (a private copy of std/core, used by the mutation selftests).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
[ "$#" -eq 2 ] || { echo "usage: build_unit.sh UNIT OUTPUT" >&2; exit 2; }
[ -x "${BOOT_COMPILER:-}" ] || { echo "build_unit.sh: BOOT_COMPILER is not an executable" >&2; exit 2; }
exec sh "$HERE/../../../tools/boot_vpi.sh" "$1" -o "$2" --arena-mb "${ARENA_MB:-48}" --root sc="${VT_STDLIB_ROOT:-$VETRA/std/core}" --root bt="$VETRA/platform/vdk/lib" --root tk="$VETRA/tests/stdlib/support/text"
