#!/bin/sh
# Builds the machine (vvm) with the first-stage compiler: vvm/build.sh [output] [target]. The target is x86_64 (default, with the compiled tier),
# aarch64 or riscv64 (each with its compiled tier); a third argument "interp" builds any target without the compiled tier. The toolchain is built the same way
# the stage tests do (assembler seed -> first stage -> compiler), temp files stay under $TMPDIR (default /root/.tmp).
set -eu
HERE=$(cd "$(dirname "$0")" && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')
SEED=$HERE/../../tools/vetrac/seed/v_0_0_0/x86_64/LINUX
OUT=${1:-$HERE/vvm}
TARGET=${2:-x86_64}
LIST=parts.list
TFLAG=""
case $TARGET in aarch64) LIST=parts_arm.list; TFLAG=--target=aarch64;; riscv64) LIST=parts_rv.list; TFLAG=--target=riscv64;; x86_64) ;; *) echo "unknown target $TARGET"; exit 2;; esac
[ "${3:-}" = interp ] && LIST=parts_portable.list
W=${TMPDIR:-/root/.tmp}/vvm_build_$$
mkdir -p "$W" && trap 'rm -rf "$W"' EXIT
: > "$W/vvm.vtra"
while read -r p; do
  [ -n "$p" ] || continue
  # the loop file contributes only what precedes the loop itself; the loop comes in variants below
  if [ "$p" = exec/interpreter/loop.vtra ]; then sed '/^# begin loop$/,$d' "$HERE/$p" >> "$W/vvm.vtra"; else cat "$HERE/$p" >> "$W/vvm.vtra"; fi
  printf '\n' >> "$W/vvm.vtra"
done < "$HERE/$LIST"
# the loop without step counting is derived from the counted one: lines tagged [count] are dropped
# the loop exists in three variants made from one text: counted (step budget, trace), fast, and tiered (counters and compiled code)
LOOP="$HERE/exec/interpreter/loop.vtra"
sed -n '/^# begin loop$/,/^# end loop$/p' "$LOOP" | grep -v '\[tier\]' | grep -v '\[hook\]' | grep -v '\[ctx\]' >> "$W/vvm.vtra"
sed -n '/^# begin loop$/,/^# end loop$/p' "$LOOP" | grep -v '\[tier\]' | sed 's/vm_run(/vm_run_hook(/' >> "$W/vvm.vtra"
sed -n '/^# begin loop$/,/^# end loop$/p' "$LOOP" | grep -v '\[count\]' | grep -v '\[tier\]' | grep -v '\[hook\]' | grep -v '\[ctx\]' | sed 's/vm_run(/vm_run_fast(/' >> "$W/vvm.vtra"
sed -n '/^# begin loop$/,/^# end loop$/p' "$LOOP" | grep -v '\[count\]' | grep -v '\[hook\]' | sed 's/vm_run(/vm_run_tier(/' >> "$W/vvm.vtra"
sh \"$(printf '%s' \"$SEED/assemble.sh\" | sed 's|^\(.*\)/vetra/vdk/|\1/.dmp/.scripts/vdk/|')\" "$W/stage1.vtra"
( cd "$W" && as --64 "$SEED/seed.s" -o seed.o && ld seed.o -o seed && ./seed stage1.vtra -o stage1 && ./stage1 stage1.vtra -o stage2 && ./stage2 vvm.vtra $TFLAG -o "$OUT" )
echo "built $OUT"
