#!/bin/sh
# build_unit.sh UNIT OUTPUT : compile one test unit of the compress suite with the bootstrap compiler (path A of vtest.sh).
# Roots: sc (the std/core sources, or VT_STDLIB_ROOT for the mutation selftest), bt (seed libraries), tk (support/text), ck (this folder).
# Environment: BOOT_COMPILER (required), ARENA_MB (default 64).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../../" && pwd)
[ "$#" -eq 2 ] || { echo "usage: build_unit.sh UNIT OUTPUT" >&2; exit 2; }
[ -x "${BOOT_COMPILER:-}" ] || { echo "build_unit.sh: BOOT_COMPILER is not an executable" >&2; exit 2; }
exec sh "$HERE/../../../tools/boot_vpi.sh" "$1" -o "$2" --arena-mb "${ARENA_MB:-64}" --root sc="${VT_STDLIB_ROOT:-$VETRA/std/core}" --root bt="$VETRA/platform/vdk/lib" --root tk="$VETRA/tests/stdlib/support/text" --root ck="$HERE"
