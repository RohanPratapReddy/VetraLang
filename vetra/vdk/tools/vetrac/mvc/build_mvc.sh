#!/bin/sh
# Builds mvc. Usage: sh build_mvc.sh <output> [compiler]
# The modules named by the facades are concatenated into one unit, with the library root appended. The compiler is compl (or a compatible
# compiler taking "build -o"); with MVC_SELF=1 the compiler is an mvc binary, which makes mvc build itself.
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
if [ $# -lt 1 ]; then
    echo "usage: sh build_mvc.sh <output> [compiler]" >&2
    exit 2
fi
OUT=$1
CC=${2:-/root/.tmp/compl_stable}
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
{
    echo '$lang: 6;'
    while read -r file; do
        sed '/^\$lang:/d' "$file"
    done < "$WORK/list"
    printf '$fn: library_root() -> ptr { $ret "%s/library"; }\n' "$HERE"
} > "$WORK/mvc_unit.vtra"

if [ -n "${MVC_UNIT:-}" ]; then
    cp "$WORK/mvc_unit.vtra" "$MVC_UNIT"
fi
"$CC" build "$WORK/mvc_unit.vtra" -o "$OUT"
