#!/bin/sh
# Builds mvc by a full bootstrap chain. Usage: sh build_mvc.sh <output> [compiler]
#
# Without a compiler the chain starts at the assembly seed (vetrac/seed, read only) and needs no published binary: the seed route of compl
# (vcmd/build_compl.sh) builds compl, and that compiler builds the first mvc. A given compiler must know the file tag line "$sync;" that
# begins the unit: a compl published before the tag refuses it. With a compiler (compl, or any compiler taking
# "build file -o out") the chain starts there. Either way the first mvc builds mvc, that result builds mvc again, the two must be byte
# identical, and the last one is the output.
#
# Environment: MVC_STAGE=first stops after the first mvc; MVC_UNIT=FILE keeps a copy of the concatenated unit; MVC_LIBRARY_ROOT=DIR is the
# library folder written into the binary (default: the one beside this script); TMPDIR is the scratch folder (default /root/.tmp).
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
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
    for name in $(sed -n 's/^\$module: *\([^;]*\);.*$/\1/p' "$1/vpi.vtra"); do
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
# every source of mvc carries the file tag "$sync;" as its first line. Only the first line of a file tags it, so each file is seen to carry the
# tag, its own is taken out and the unit gets one
while read -r file; do
    if [ "$(head -n 1 "$file")" != '$sync;' ]; then
        echo "build_mvc.sh: the first line of $file is not '\$sync;'" >&2
        exit 1
    fi
done < "$WORK/list"
{
    echo '$sync;'
    echo '$lang: 6;'
    while read -r file; do
        sed -e '1d' -e '/^\$lang:/d' "$file"
    done < "$WORK/list"
    printf '$fn: library_root() -> ptr { $ret "%s"; }\n' "${MVC_LIBRARY_ROOT:-$HERE/library}"
} > "$WORK/mvc_unit.vtra"

if [ -n "${MVC_UNIT:-}" ]; then
    cp "$WORK/mvc_unit.vtra" "$MVC_UNIT"
fi
if [ -z "$CC" ]; then
    CC=$WORK/compl
    TMPDIR=$WORK sh "$HERE/../../vcmd/build_compl.sh" "$CC"
fi
# the first stage is only a stepping stone (the fixpoint below is built by mvc in strict mode), so a foreign compiler reads the unit in its
# relaxed dialect: stricter rules of later compl versions then do not stop the chain
# an mvc as the starting compiler takes the relaxed dialect only in its production build
FIRST_BUILD=
if "$CC" --help 2>&1 | grep -q -- '--build=development'; then FIRST_BUILD=--build=production; fi
"$CC" build $FIRST_BUILD --seed-dialect "$WORK/mvc_unit.vtra" -o "$WORK/first"
if [ "${MVC_STAGE:-}" = first ]; then
    cp "$WORK/first" "$OUT"
    exit 0
fi
# the compiler itself is a deployed tool: production build, with overflow, shift and index checks on
"$WORK/first" build --build=production "$WORK/mvc_unit.vtra" -o "$WORK/second"
"$WORK/second" build --build=production "$WORK/mvc_unit.vtra" -o "$WORK/third"
cmp -s "$WORK/second" "$WORK/third" || { echo "build_mvc.sh: mvc does not rebuild itself byte for byte" >&2; exit 1; }
cp "$WORK/second" "$OUT"
