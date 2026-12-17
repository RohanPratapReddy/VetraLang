#!/bin/sh
# Builds the machine (vvm) with the main compiler (compl) instead of the first-stage chain: vvm/build_compl.sh <compl> [output]
# The sources are the same parts as build.sh (x86_64, compiled tier); compl reads them in the first-stage dialect (--seed-dialect) with wrapping arithmetic.
set -eu
HERE=$(cd "$(dirname "$0")" && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')
COMPL=${1:?compiler}
OUT=${2:-$HERE/vvm}
W=${TMPDIR:-/root/.tmp}/vvm_compl_build_$$
mkdir -p "$W" && trap 'rm -rf "$W"' EXIT
: > "$W/vvm.vtra"
while read -r p; do
  [ -n "$p" ] || continue
  if [ "$p" = exec/interpreter/loop.vtra ]; then sed '/^# begin loop$/,$d' "$HERE/$p" >> "$W/vvm.vtra"; else cat "$HERE/$p" >> "$W/vvm.vtra"; fi
  printf '\n' >> "$W/vvm.vtra"
done < "$HERE/parts.list"
LOOP="$HERE/exec/interpreter/loop.vtra"
sed -n '/^# begin loop$/,/^# end loop$/p' "$LOOP" | grep -v '\[tier\]' | grep -v '\[hook\]' | grep -v '\[ctx\]' >> "$W/vvm.vtra"
sed -n '/^# begin loop$/,/^# end loop$/p' "$LOOP" | grep -v '\[tier\]' | sed 's/vm_run(/vm_run_hook(/' >> "$W/vvm.vtra"
sed -n '/^# begin loop$/,/^# end loop$/p' "$LOOP" | grep -v '\[count\]' | grep -v '\[tier\]' | grep -v '\[hook\]' | grep -v '\[ctx\]' | sed 's/vm_run(/vm_run_fast(/' >> "$W/vvm.vtra"
sed -n '/^# begin loop$/,/^# end loop$/p' "$LOOP" | grep -v '\[count\]' | grep -v '\[hook\]' | sed 's/vm_run(/vm_run_tier(/' >> "$W/vvm.vtra"
# compl writes a container and pbc, which stands beside it, makes the program
COMPL="$COMPL" sh "$HERE/../../tools/vetrac/compile_native.sh" --seed-dialect --profile=release "$W/vvm.vtra" -o "$OUT"
