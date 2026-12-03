#!/bin/sh
# Builds the `vetra` front end: the compiler parts (read only, listed in vetrac/compl/vpi.vtra) followed by the units listed in the
# facades of vetrac/encrypt and vcmd, as one seed dialect unit.
#   sh build_front.sh <compl binary> <output> <work directory> [extra unit with its own main]
# With an extra unit (used by the tests) that unit's main replaces the front end's main.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
compl_bin=$1
out=$2
work=$3
extra=${4:-}
compl_src=$here/../vetrac/compl
mkdir -p "$work"
unit=$work/front_unit.vtra
: > "$unit"

# facade expansion: `$module: path;  # tag` lines; a path ending in vpi.vtra is another facade
expand() (
    dir=$(dirname "$1")
    sed -n -E 's/^\$module: ([^;]+);[[:space:]]*#[[:space:]]*seal[[:space:]]*$/\1/p' "$1" | while read -r part; do
        case $part in
            */vpi.vtra) expand "$dir/$part" ;;
            *) cat "$dir/$part"; echo ;;
        esac
    done
)

sed -n -E 's/^\$module: ([^;]+);[[:space:]]*#[[:space:]]*(both|full)[[:space:]]*$/\1/p' "$compl_src/vpi.vtra" | while read -r part; do
    cat "$compl_src/$part"; echo
done | sed 's/^\$fn: main(int64 argc, ptr argv) -> int64 {$/$fn: compl_main(int64 argc, ptr argv) -> int64 {/' >> "$unit"
printf '$fn: prelude_path() -> ptr { $ret "%s"; }\n' "$(cd "$compl_src" && pwd)/prelude.vtra" >> "$unit"
expand "$here/../vetrac/encrypt/vpi.vtra" >> "$unit"
expand "$here/vpi.vtra" >> "$unit"
if [ -n "$extra" ]; then
    cat "$extra" >> "$unit"
else
    cat >> "$unit" <<'MAIN'
$fn: main(int64 argc, ptr argv) -> int64 {
    $var: ptr cx <- $sys_mmap(65536) as ptr;
    init_compiler(cx);
    $ret front_main(cx, argc, argv);
}
MAIN
fi
"$compl_bin" --seed-dialect --profile=release "$unit" -o "$out"
