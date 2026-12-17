#!/bin/sh
# builds the command line tools of this folder: build_tools.sh <compiler> <new or existing output folder>, one compiler process at a time
set -eu
[ $# -eq 2 ] || { echo "usage: build_tools.sh <compiler> <output folder>" >&2; exit 2; }
compiler=$1
out=$2
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')
mkdir -p -- "$out"
# compl writes a container and pbc, which stands beside it, makes the program
native=$root/vetrac/compile_native.sh
for tool in var vpackage vfmt vlint vetradoc vtest vmake vdigest; do
    COMPL="$compiler" sh "$native" "$root/$tool/$tool.vtra" -o "$out/$tool"
done
native=$root/vetrac/compile_native.sh
COMPL="$compiler" sh "$native" "$root/vdb/program.vtra" -o "$out/vdb"
# tools of the folders below vetrac
COMPL="$compiler" sh "$native" "$root/mvc_cmd/program.vtra" -o "$out/mvc_cmd"
COMPL="$compiler" sh "$native" "$root/vetrac/compl/bytecode/vbf/vcf2bin.vtra" -o "$out/vcf2bin"
# the installer takes its target and spawn modules from the command line
COMPL="$compiler" sh "$native" --prelude="$root/vetrac/compl/prelude.vtra" --target=x86_64-linux --with="$root/installer/core/platform/target_meta.vtra" --with="$root/installer/core/platform/spawn_posix.vtra" --seed-dialect --profile=release "$root/installer/core/program.vtra" -o "$out/vetra_installer"
# vcfpack is built on the shared base of the compiler
{ cat "$root/vetrac/pbc/shared/base/base.vtra" "$root/vetrac/compl/bytecode/vbf/vcfpack.vtra"; echo '$fn: tool_label_text(ptr cx) -> ptr { $ret "vcfpack"; }'; } > "$out/vcfpack_unit.vtra"
COMPL="$compiler" sh "$native" --seed-dialect --profile=release "$out/vcfpack_unit.vtra" -o "$out/vcfpack"
rm -f -- "$out/vcfpack_unit.vtra"
