#!/bin/sh
# Builds mvc by a full bootstrap chain. Usage: sh build_mvc.sh <output> [compiler]
#
# Without a compiler the chain starts at the assembly seed (vetrac/seed, read only) and needs no published binary: the seed route of compl
# (vcmd/build_compl.sh) builds compl, and that compiler makes the first mvc. With a compl that has its pbc beside it the chain starts there. mvc writes the VBF container only, so it no longer builds itself: compl and pbc make the program
# twice from the same unit, the two must be byte identical, and the program must write the container of its own unit.
#
# Environment: MVC_STAGE=first stops after the first mvc; MVC_UNIT=FILE keeps a copy of the concatenated unit; MVC_LIBRARY_ROOT=DIR is the
# library folder written into the binary (default: the library folder of the toolchain, vetrac/library); TMPDIR is the scratch folder (default /root/.tmp).
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')
if [ $# -lt 1 ]; then
    echo "usage: sh build_mvc.sh <output> [compiler]" >&2
    exit 2
fi
OUT=$1
CC=${2:-}
SCRATCH=${TMPDIR:-/root/.tmp}
WORK=$(mktemp -d "$SCRATCH/mvc-build.XXXXXX")
trap 'rm -rf "$WORK"' EXIT

# prints the source files of the facade in folder $1, in order
sources() {
    for name in $(sed -n -E 's/^(\$pub )?\$module: *([^;]*);.*$/\2/p' "$1/vpi.vtra"); do
        if [ -f "$1/$name.vtra" ]; then
            echo "$1/$name.vtra"
        elif [ -f "$1/$name/vpi.vtra" ]; then
            (sources "$1/$name")
        else
            echo "build_mvc.sh: module $name of $1 is missing" >&2
            exit 1
        fi
    done
}
sources "$HERE" > "$WORK/list"
# every source of mvc carries the file tag "# [$sync]: [$all]" as its first line. The unit begins with the tag, and the tag of each file stays
# in it, where it marks that part; every file is seen to carry one, so that no part takes the mark of the part before it
while read -r file; do
    if [ "$(head -n 1 "$file")" != '# [$sync]: [$all]' ]; then
        echo "build_mvc.sh: the first line of $file is not '# [\$sync]: [\$all]'" >&2
        exit 1
    fi
done < "$WORK/list"
{
    echo '# [$sync]: [$all]'
    echo '$lang: 6;'
    while read -r file; do
        sed '/^\$lang:/d' "$file"
    done < "$WORK/list"
    printf '$fn: library_root() -> ptr { $ret "%s"; }\n' "${MVC_LIBRARY_ROOT:-$HERE/../library}"
    # the chip registry lies with the machine descriptions of pbc
    printf '$fn: pbc_root() -> ptr { $ret "%s"; }\n' "$(cd "$HERE/../pbc" && pwd)"
} > "$WORK/mvc_unit.vtra"

if [ -n "${MVC_UNIT:-}" ]; then
    cp "$WORK/mvc_unit.vtra" "$MVC_UNIT"
fi
if [ -z "$CC" ]; then
    CC=$WORK/compl
    TMPDIR=$WORK sh "$(printf '%s' "$HERE/../../vcmd/build_compl.sh" | sed 's|^\(.*\)/vetra/vdk/|\1/.dmp/.scripts/vdk/|')" "$CC"
fi
# compl writes the container and pbc, which stands beside it, makes the program (compile_native.sh); the unit is read in the relaxed dialect of the
# seed, as the first stage always was
[ "$(basename "$CC")" = compl ] && [ -x "$(dirname "$CC")/pbc" ] || { echo "build_mvc.sh: the compiler must be a compl with its pbc beside it" >&2; exit 2; }
COMPL=$CC sh "$HERE/../compile_native.sh" --seed-dialect "$WORK/mvc_unit.vtra" -o "$WORK/first"
if [ "${MVC_STAGE:-}" = first ]; then
    cp "$WORK/first" "$OUT"
    exit 0
fi
# mvc writes the VBF container only and pbc makes the program, so mvc no longer builds itself: the program is made twice from the same unit by
# compl and pbc, and the two must be byte identical
COMPL=$CC sh "$HERE/../compile_native.sh" --seed-dialect "$WORK/mvc_unit.vtra" -o "$WORK/second"
cmp -s "$WORK/first" "$WORK/second" || { echo "build_mvc.sh: the program of mvc is not made byte for byte again" >&2; exit 1; }
# the container of mvc's own unit, written by the program just made, is read by pbc without a refusal
"$WORK/first" build --build=production "$WORK/mvc_unit.vtra" -o "$WORK/self.vbf"
cp "$WORK/second" "$OUT"
