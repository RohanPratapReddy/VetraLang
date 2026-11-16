#!/bin/sh
# build_unit.sh UNIT OUTPUT : compile one test unit of tests/platform/vc with the bootstrap compiler (BOOT_COMPILER) against the VC, std/core and std/crypto sources.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
[ "$#" -eq 2 ] || { echo "usage: build_unit.sh UNIT OUTPUT" >&2; exit 2; }
[ -x "${BOOT_COMPILER:-}" ] || { echo "build_unit.sh: BOOT_COMPILER is not an executable" >&2; exit 2; }
exec sh "$(dirname "$0")/../../tools/boot_pk.sh" "$1" -o "$2" --arena-mb "${ARENA_MB:-48}" --root sc="$VETRA/std/core/src" --root bt="$VETRA/bootstrap/lib" --root tk="$VETRA/tests/stdlib/support_text" --root ck="$VETRA/tests/stdlib/support_crypto" --root cr="$VETRA/std/crypto/src" --root vc="$VETRA/platform/vc/src" --root fx="$HERE"
