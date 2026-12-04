#!/bin/sh
# Builds the lowering program: _from/build_lowering.sh <output> [compiler]
# The program is the sources of the main compiler (all parts of compl/vpi.vtra, its entry function renamed) followed by the modules named by
# the facades of this folder. Nothing under compl is changed. COMPL_SOURCE selects another copy of the compiler sources; the compiler defaults
# to compl/compl (build it with vdk/tools/vcmd/build_compl.sh). Scratch goes under TMPDIR (default /root/.tmp).
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
SRC=$(cd "${COMPL_SOURCE:-$HERE/../../compl}" && pwd)
OUT=${1:?usage: build_lowering.sh <output> [compiler]}
CC=${2:-$SRC/compl}
[ -x "$CC" ] || { echo "build_lowering: no compiler at $CC" >&2; exit 2; }
B=${TMPDIR:-/root/.tmp}
mkdir -p "$B"
# a folder that mktemp makes itself, under an unpredictable name and for this user only: one prepared by somebody else is never used
W=$(mktemp -d "$B/lowering_build.XXXXXXXXXX") || { echo "build_lowering: no scratch folder under $B" >&2; exit 2; }
trap 'rm -rf "$W"' EXIT
: > "$W/compiler.vtra"
sed -n -E 's/^\$module: ([^;]+);[[:space:]]*#[[:space:]]*(both|full)[[:space:]]*$/\1/p' "$SRC/vpi.vtra" | while read -r p; do
  cat "$SRC/$p" >> "$W/compiler.vtra"; printf '\n' >> "$W/compiler.vtra"
done
sed 's/^\$fn: main(int64 argc, ptr argv)/$fn: compl_driver_main(int64 argc, ptr argv)/' "$W/compiler.vtra" > "$W/program.vtra"
grep -q '^\$fn: compl_driver_main(' "$W/program.vtra" || { echo "build_lowering: the compiler entry function was not found" >&2; exit 2; }
# the modules of one facade, in order; a name that is a folder is a nested facade
modules() {
  sed -n -E 's/^(\$pub )?\$module: ([a-z_]+);.*$/\2/p' "$1/vpi.vtra" | while read -r name; do
    if [ -d "$1/$name" ]; then modules "$1/$name"; else printf '%s\n' "$1/$name.vtra"; fi
  done
}
{ modules "$HERE"; modules "$HERE/../_to"; } | while read -r f; do
  cat "$f" >> "$W/program.vtra"; printf '\n' >> "$W/program.vtra"
done
printf '$fn: prelude_path() -> ptr { $ret "%s/prelude.vtra"; }\n' "$SRC" >> "$W/program.vtra"
"$CC" --seed-dialect --profile=release "$W/program.vtra" -o "$OUT"
