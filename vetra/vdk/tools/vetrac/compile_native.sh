#!/bin/sh
# Turns Vetra source into an executable (or into a GPU module) in two steps: compl writes the VBF container, pbc lowers it. The command line is the one
# compl had before the two were split, so a caller changes only the name of the program it runs:
#
#   compile_native.sh [options] source.vtra -o output          source to program
#   compile_native.sh --from-vbf file.vbf -o output [options]  a container to program (pbc alone)
#
# --lib stops after compl: the container is the output. Options for compl alone (--prelude, --with, --no-prelude, --seed-dialect, --ssa, ...) go to compl; --target, --profile and --entry go to both;
# --gpu-arch, --gpu-baseline, --gpu-cubin-dir and -O0..-O3 go to pbc. --emit-vbf FILE keeps the container as well.
# COMPL and PBC name the two programs; by default they are the files "compl" and "pbc" next to this script. The exit status is that of the first
# step that fails. The container goes to a scratch folder under TMPDIR (default /root/.tmp) and is removed afterwards.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
COMPL=${COMPL:-$HERE/compl}
PBC=${PBC:-$(dirname "$COMPL")/pbc}
# the folder vetrac/pbc holds the sources: only a file counts as the program
[ -f "$PBC" ] && [ -x "$PBC" ] || PBC=$HERE/pbc

out=""
src=""
has_target=0
from=""
keep=""
lib=0
# the arguments are kept as words in two files so that spaces in them survive
W=$(mktemp -d "${TMPDIR:-/root/.tmp}/native.XXXXXX") || exit 2
trap 'rm -rf "${W:?}"' EXIT INT TERM
: > "$W/c"
: > "$W/p"
put() { printf '%s\n' "$2" >> "$W/$1"; }
while [ $# -gt 0 ]; do
  case "$1" in
    -o) out=$2; shift ;;
    --lib) lib=1; put c "$1" ;;
    --from-vbf) from=$2; shift ;;
    --emit-vbf) keep=$2; shift ;;
    --target) has_target=1; put c "$1"; put c "$2"; put p "$1=$2"; shift ;;
    --entry|--profile) put c "$1"; put c "$2"; put p "$1=$2"; shift ;;
    --target=*) has_target=1; put c "$1"; put p "$1" ;;
    --entry=*|--profile=*) put c "$1"; put p "$1" ;;
    --gpu-arch=*|--gpu-baseline=*|--gpu-cubin-dir=*|-O0|-O1|-O2|-O3) put p "$1" ;;
    *.vtra) src=$1; put c "$1" ;;
    *) put c "$1" ;;
  esac
  shift
done
[ -n "$out" ] || { echo "compile_native: no output file given (-o)" >&2; exit 2; }

# runs a program with the words of a list file (one per line) after the words given here
xargs_run() {
  prog=$1; list=$2; shift 2
  while IFS= read -r line; do set -- "$@" "$line"; done < "$list"
  "$prog" "$@"
}

# puts the line "artifact_sha256 = <digest of the file>" after the container digest of an audit record
add_artifact_digest() {
  sum=$(sha256sum "$2") || return 1
  sum=${sum%% *}
  awk -v s="$sum" '{ print } /^container_sha256 = /{ print "artifact_sha256 = " s }' "$1" > "$1.new" && mv -f "$1.new" "$1"
}

if [ -n "$from" ]; then
  xargs_run "$PBC" "$W/p" "$from" -o "$out"
  exit $?
fi
# --emit-vbf is passed on only when the caller asked for it: compl refuses to write an explicit container of a module with a synchrony region (the
# container cannot carry it), while the container that only goes to pbc is not refused (native code runs as written)
box=${keep:-$W/unit.vbf}
if [ -n "$keep" ]; then xargs_run "$COMPL" "$W/c" --emit-vbf "$box" -o "$box"; else xargs_run "$COMPL" "$W/c" -o "$box"; fi
rc=$?
[ "$rc" = 0 ] || exit "$rc"
# the records that compl writes beside its output (the synchrony report, the audit of the bypass blocks) belong beside the program
for ext in sync-report.vcf bare-audit.vcf; do
  [ -f "$box.$ext" ] && mv -f "$box.$ext" "$out.$ext"
done
# a run that only checks (--sync=check, --bypass=check, --check) writes no container: there is nothing to lower and nothing is wrong
[ -s "$box" ] || exit 0
# a library has no entry: its container is the result
if [ "$lib" = 1 ]; then
  cp "$box" "$out" || exit 1
  if [ -f "$out.bare-audit.vcf" ]; then add_artifact_digest "$out.bare-audit.vcf" "$out" || exit 1; fi
  exit 0
fi
xargs_run "$PBC" "$W/p" "$box" -o "$out"
rc=$?
[ "$rc" = 0 ] || exit "$rc"
# the audit of the bypass blocks names the container; the program that came out of it gets its own line
audit=$out.bare-audit.vcf
if [ -f "$audit" ]; then add_artifact_digest "$audit" "$out" || exit 1; fi
# the loops of the source with the pool "gpu" are kernels (compl writes them for a GPU target only): one PTX file for each, par_kernel_<n>.ptx, in VETRA_PTX_DIR or beside the output, which the program
# loads when it runs the loop (vlib hw/gpu/par_gpu). Only the first module is counted, and only when the program is not itself built for a GPU
[ "$has_target" = 0 ] || exit 0
[ -n "$src" ] && [ -f "$src" ] || exit 0
count=$(grep -o '\$pool <- "gpu"' "$src" | wc -l)
k=1
while [ "$k" -le "$count" ]; do
  xargs_run "$COMPL" "$W/c" --target=nvptx64 --entry="par_kernel_$k" -o "$W/kernel.vbf" || exit $?
  "$PBC" --target=nvptx64 --entry="par_kernel_$k" "$W/kernel.vbf" -o "${VETRA_PTX_DIR:-$(dirname "$out")}/par_kernel_$k.ptx" || exit $?
  k=$((k + 1))
done
exit 0
