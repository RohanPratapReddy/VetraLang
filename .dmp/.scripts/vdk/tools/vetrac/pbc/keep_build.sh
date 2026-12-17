#!/bin/sh
# Builds the whole pbc program: pbc/build_pbc.sh <output> [compl [pbc_core]]
# pbc is the one program that makes machine code, assembly, objects and programs from a container, and that lowers other languages into a container. Its unit is
# the build list of pbc/command/vpi.vtra (the lines tagged both, boot, full and lower, in order; a line may name a folder whose facade lists the modules), the
# sources of mvc (whose container pbc reads) with the names that the rest shares given the prefix native_ (rename_shared_names.awk, beside this script), and the
# names of the folders. compl and pbc_core (the program of the same list without the lowering, built by vcmd/build_compl.sh) turn the unit into the program.
# Scratch goes under TMPDIR (default /root/.tmp).
set -eu
SCRIPTS=$(cd "$(dirname "$0")" && pwd)
HERE=$(printf '%s\n' "$SCRIPTS" | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')
MVC=$(cd "$HERE/../mvc" && pwd)
PBC_SRC=$HERE
SRC=$(cd "${COMPL_SOURCE:-$HERE/../compl}" && pwd)
OUT=${1:?usage: build_pbc.sh <output> [compl [pbc_core]]}
CC=${2:-$SRC/compl}
CORE=${3:-$(dirname "$CC")/pbc_core}
[ -x "$CC" ] || { echo "build_pbc: no compiler at $CC" >&2; exit 2; }
[ -x "$CORE" ] || { echo "build_pbc: no pbc_core at $CORE" >&2; exit 2; }
B=${TMPDIR:-/root/.tmp}
mkdir -p "$B"
W=$(mktemp -d "$B/pbc_build.XXXXXXXXXX") || { echo "build_pbc: no scratch folder under $B" >&2; exit 2; }
: keep
TAG='# [$sync]: [$all]'
# the files of a facade, in order; a name that is a folder is a nested facade
modules() {
  sed -n -E 's/^(\$pub )?\$module: ([^;]+);.*$/\2/p' "$1/vpi.vtra" | while read -r name; do
    if [ -d "$1/$name" ]; then modules "$1/$name"; else printf '%s\n' "$1/$name.vtra"; fi
  done
}
# one line of the build list is a file (name ends in .vtra), a module of the list's folder, or a folder with a facade
emit() {
  case $1 in
    *.vtra) printf '%s\n' "$PBC_SRC/command/$1" ;;
    *) if [ -d "$PBC_SRC/command/$1" ]; then modules "$PBC_SRC/command/$1"; else printf '%s\n' "$PBC_SRC/command/$1.vtra"; fi ;;
  esac
}
cat_part() {
  case $(sed -n 1p "$1") in
    '# [$sync]: [$all]'* | '# [$async]: [$all]'*) ;;
    *) printf '%s\n' "$TAG" ;;
  esac
  cat "$1"; printf '\n'
}
printf '%s\n' "$TAG" > "$W/core.vtra"; : > "$W/lower.vtra"; : > "$W/native.vtra"
sed -n -E 's/^\$module: ([^;#]+);[[:space:]]*(#[[:space:]]*(both|boot|full|slim|lower|native))?[[:space:]]*$/\1 \3/p' "$PBC_SRC/command/vpi.vtra" | while read -r p t; do
  [ -z "$t" ] && t=both
  case $t in
    both|full) emit "$p" | while read -r f; do cat_part "$f" >> "$W/core.vtra"; done ;;
    lower) emit "$p" | while read -r f; do cat_part "$f" >> "$W/lower.vtra"; done ;;
    native) emit "$p" | while read -r f; do sed '/^\$lang:/d' "$f" >> "$W/native.vtra"; printf '\n' >> "$W/native.vtra"; done ;;
  esac
done
# the sources of mvc, whose facades may name a folder by its path
sources() {
  for name in $(sed -n -E 's/^(\$pub )?\$module: *([^;]*);.*$/\2/p' "$1/vpi.vtra"); do
    if [ -f "$1/$name.vtra" ]; then echo "$1/$name.vtra"; else (sources "$1/$name"); fi
  done
}
{ sources "$MVC" | while read -r f; do sed '/^\$lang:/d' "$f"; done
  cat "$W/native.vtra"
  printf '$fn: library_root() -> ptr { $ret "%s/library"; }\n' "$MVC"; } > "$W/mvc.vtra"
cat "$W/core.vtra" "$W/lower.vtra" > "$W/others.vtra"
# the code of pbc names some of mvc's definitions with the prefix native_ whether or not the rest of the unit defines the same name: those get the prefix always
grep -ohE 'native_[A-Za-z_0-9]+' "$W/others.vtra" | sort -u | sed 's/^native_//' | while read -r n; do printf '$const: int64 %s <- 0;\n' "$n"; done >> "$W/others.vtra"
awk -f "$SCRIPTS/rename_shared_names.awk" "$W/others.vtra" "$W/mvc.vtra" "$W/mvc.vtra" > "$W/mvc_renamed.vtra"
cat "$W/core.vtra" "$W/mvc_renamed.vtra" "$W/lower.vtra" > "$W/program.vtra"
printf '$fn: prelude_path() -> ptr { $ret "%s/prelude.vtra"; }\n' "$SRC" >> "$W/program.vtra"
printf '$fn: pbc_root() -> ptr { $ret "%s"; }\n' "$PBC_SRC" >> "$W/program.vtra"
# PBC_UNIT=FILE keeps a copy of the concatenated unit
[ -z "${PBC_UNIT:-}" ] || cp "$W/program.vtra" "$PBC_UNIT"
COMPL="$CC" PBC="$CORE" sh "$HERE/../compile_native.sh" --seed-dialect --profile=release "$W/program.vtra" -o "$OUT"
