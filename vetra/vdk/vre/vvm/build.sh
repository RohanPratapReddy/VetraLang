#!/bin/sh
# Builds the machine (vvm) with the first-stage compiler: vvm/build.sh [output]. The toolchain is built the same way
# the stage tests do (assembler seed -> first stage -> compiler), temp files stay under $TMPDIR (default /root/.tmp).
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
SEED=$HERE/../../tools/vetrac/seed/v0.0.0/x86_64/LINUX
OUT=${1:-$HERE/vvm}
W=${TMPDIR:-/root/.tmp}/vvm_build_$$
mkdir -p "$W" && trap 'rm -rf "$W"' EXIT
: > "$W/vvm.vtra"
while read -r p; do
  [ -n "$p" ] || continue
  # the loop file contributes only what precedes the loop itself; the loop comes in variants below
  if [ "$p" = exec/interpreter/loop.vtra ]; then sed '/^# begin loop$/,$d' "$HERE/$p" >> "$W/vvm.vtra"; else cat "$HERE/$p" >> "$W/vvm.vtra"; fi
  printf '\n' >> "$W/vvm.vtra"
done < "$HERE/parts.list"
# the loop without step counting is derived from the counted one: lines tagged [count] are dropped
# the loop exists in three variants made from one text: counted (step budget, trace), fast, and tiered (counters and compiled code)
LOOP="$HERE/exec/interpreter/loop.vtra"
sed -n '/^# begin loop$/,/^# end loop$/p' "$LOOP" | grep -v '\[tier\]' | grep -v '\[hook\]' | grep -v '\[ctx\]' >> "$W/vvm.vtra"
sed -n '/^# begin loop$/,/^# end loop$/p' "$LOOP" | grep -v '\[tier\]' | sed 's/vm_run(/vm_run_hook(/' >> "$W/vvm.vtra"
sed -n '/^# begin loop$/,/^# end loop$/p' "$LOOP" | grep -v '\[count\]' | grep -v '\[tier\]' | grep -v '\[hook\]' | grep -v '\[ctx\]' | sed 's/vm_run(/vm_run_fast(/' >> "$W/vvm.vtra"
sed -n '/^# begin loop$/,/^# end loop$/p' "$LOOP" | grep -v '\[count\]' | grep -v '\[hook\]' | sed 's/vm_run(/vm_run_tier(/' >> "$W/vvm.vtra"
sh "$SEED/assemble.sh" "$W/stage1.vtra"
( cd "$W" && as --64 "$SEED/seed.s" -o seed.o && ld seed.o -o seed && ./seed stage1.vtra -o stage1 && ./stage1 stage1.vtra -o stage2 && ./stage2 vvm.vtra -o "$OUT" )
echo "built $OUT"
