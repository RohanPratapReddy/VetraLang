#!/bin/sh
# gradient_store.sh : build and run the gradient store tool (POSIX sh). The compiler comes from BOOT_COMPILER or the bootstrap toolchain script of the test support.
# Usage: sh gradient_store.sh build OUTPUT       compile the tool to OUTPUT
#        sh gradient_store.sh build-stores CSV HOT COLD [raw]   build both stores from the source file (tool built into a scratch folder)
# Commands of the built tool: see commands.vtra (descriptors 3, 4, 5 carry files; for example: tool verify 3<hot.vgsh 4<cold.vgsc 5<source.csv).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
export LC_ALL=C
[ -x "${BOOT_COMPILER:-}" ] || BOOT_COMPILER=$(sh "$VETRA/tests/stdlib/support/runtime/toolchain.sh") || { echo "gradient_store.sh: no compiler" >&2; exit 1; }
compile() {
    "$BOOT_COMPILER" "$HERE/store_tool_main.vtra" -o "$1" --arena-mb "${ARENA_MB:-64}" --root sc="$VETRA/std/core" --root stdlib="$VETRA/std/core" --root sg="$VETRA/std/graphs" --root bt="$VETRA/platform/vdk/lib" --root vvm="$VETRA/platform/vvm" --root cr="$VETRA/std/crypto" --root vr="$VETRA/platform/vre" --root ps="$VETRA/platform" --lang 8
}
case ${1:-} in
build) [ -n "${2:-}" ] || { echo "usage: gradient_store.sh build OUTPUT" >&2; exit 2; }; compile "$2" ;;
build-stores)
    [ "$#" -ge 4 ] || { echo "usage: gradient_store.sh build-stores CSV HOT COLD [raw]" >&2; exit 2; }
    T=$(mktemp -d "${TMPDIR:-/root/.tmp}/gstool.XXXXXX") || exit 99
    trap 'rm -rf "$T"' EXIT
    compile "$T/tool" || exit 1
    "$T/tool" build-both ${5:-} < "$2" > "$3" 3> "$4" ;;
*) echo "usage: gradient_store.sh build OUTPUT | build-stores CSV HOT COLD [raw]" >&2; exit 2 ;;
esac
