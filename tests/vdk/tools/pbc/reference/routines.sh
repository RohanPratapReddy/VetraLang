#!/bin/sh
# Tests the routines of pbc (compile/machine/common/routines.vtra): an instruction the back end has no direct lowering for is split into smaller instructions, taken from the
# reference table, or stops the build with "unknown vbf/dcvbf command". The back end is made to refuse a class of instructions with --refuse-direct; every chain must give a program
# that exits with the same status as the direct one (x86_64, run on this machine), and a chain with no way out must stop with the error.
# usage: routines.sh <pbc program> <mvc program> <scratch folder> [<compl program>]      (scratch under /root/.tmp). Exit 0 when every check passed. With compl, the time counter and the
# vector blocks are tried too (mvc has no source form for them).
PBC=${1:?usage: routines.sh <pbc> <mvc> <scratch>}
MVC=${2:?usage: routines.sh <pbc> <mvc> <scratch>}
S=${3:?usage: routines.sh <pbc> <mvc> <scratch>}
HERE=$(cd "$(dirname "$0")" && pwd)
rm -rf "$S"; mkdir -p "$S"; rc=0
ulimit -c 0
"$MVC" build --float=scalar --build=production --emit-vbf -o "$S/c.vbf" "$HERE/routines_compare.vtra" > /dev/null 2>&1 || { echo "mvc could not build routines_compare"; exit 1; }
"$MVC" build --float=scalar --build=production --emit-vbf -o "$S/n.vbf" "$HERE/routines_negate.vtra" > /dev/null 2>&1 || { echo "mvc could not build routines_negate"; exit 1; }
"$PBC" build "$S/c.vbf" --target x86_64 -o "$S/direct" > "$S/direct.log" 2>&1 || { echo "direct build failed"; exit 1; }
"$S/direct"; want=$?
[ -s "$S/direct.log" ] && { echo "the direct build wrote a warning"; rc=1; }
check() {   # <refused names> <expected warning text>
  "$PBC" build "$S/c.vbf" --target x86_64 --refuse-direct="$1" -o "$S/p" > "$S/p.log" 2>&1 || { echo "FAILED to build with $1"; rc=1; return; }
  "$S/p"; got=$?
  grep -q "$2" "$S/p.log" || { echo "FAILED $1: no warning '$2'"; rc=1; return; }
  [ "$got" = "$want" ] && echo "ok  $1 (exit $got; $2)" || { echo "FAILED $1: exit $got, direct $want"; rc=1; }
}
check compare_gt "split into smaller instructions"
check compare_ge "split into smaller instructions"
check compare_ne "split into smaller instructions"
check compare_ne,compare_eq "taken from the reference table"
check compare_gt,compare_ge,compare_ne,compare_eq,compare_lt,compare_le "taken from the reference table"
check float_binary "taken from the reference table"
# the negate has a split (the sign bit turned over, with a temporary for the constant, which only the layer that makes the intermediate form can make), and gives the same exit status
"$PBC" build "$S/n.vbf" --target x86_64 -o "$S/neg_direct" > /dev/null 2>&1 || { echo "FAILED: negate, direct build"; rc=1; }
"$S/neg_direct"; negate_want=$?
"$PBC" build "$S/n.vbf" --target x86_64 --refuse-direct=float_negate -o "$S/neg" > "$S/neg.log" 2>&1 || { echo "FAILED: negate, build with the negate refused"; rc=1; }
"$S/neg"; negate_got=$?
grep -q "split into smaller instructions" "$S/neg.log" && [ "$negate_got" = "$negate_want" ] && echo "ok  float_negate (split; exit $negate_got)" || { echo "FAILED: float_negate split (exit $negate_got, direct $negate_want)"; rc=1; }
# nothing can lower a conversion when it is refused (no split, no row on this target): the build stops with the error and writes no program
"$MVC" build --float=scalar --build=production --emit-vbf -o "$S/v.vbf" "$HERE/routines_convert.vtra" > /dev/null 2>&1 || { echo "mvc could not build routines_convert"; exit 1; }
"$PBC" build "$S/v.vbf" --target x86_64 --refuse-direct=float_convert -o "$S/stop" > "$S/stop.log" 2>&1 && { echo "FAILED: the build did not stop"; rc=1; }
grep -q "unknown vbf/dcvbf command" "$S/stop.log" && [ ! -e "$S/stop" ] && echo "ok  float_convert (stopped: unknown vbf/dcvbf command)" || { echo "FAILED: no error for float_convert"; rc=1; }
"$PBC" build "$S/n.vbf" --target x86_64 --refuse-direct=nonsense -o "$S/bad" > /dev/null 2>&1 && { echo "FAILED: unknown name accepted"; rc=1; }
# the time counter (table step) and a program of vector blocks (split into lanes): containers of compl, run natively, same exit status as the direct build
if [ -n "${4:-}" ]; then
  COMPL=${4}
  ROOT=$(cd "$HERE/../../../../.." && pwd)
  mkdir -p "$S/cb"; cp "$COMPL" "$S/cb/compl"; cp "$PBC" "$S/cb/pbc"
  both() {   # <name> <source> <refused class> <expected warning>
    COMPL="$S/cb/compl" sh "$ROOT/vetra/vdk/tools/vetrac/compile_native.sh" --emit-vbf "$S/$1.vbf" "$2" -o "$S/$1_direct" > /dev/null 2>&1 || { echo "FAILED: $1, direct build"; rc=1; return; }
    "$S/$1_direct"; direct=$?
    "$PBC" build "$S/$1.vbf" --target x86_64 --refuse-direct="$3" -o "$S/$1_forced" > "$S/$1.log" 2>&1 || { echo "FAILED: $1 with $3 refused"; rc=1; return; }
    "$S/$1_forced"; forced=$?
    grep -q "$4" "$S/$1.log" && [ "$direct" = "$forced" ] && echo "ok  $3 on $1 (exit $forced; $4)" || { echo "FAILED: $3 on $1 (exit $forced, direct $direct)"; rc=1; }
  }
  both clock "$ROOT/tests/vdk/tools/translational/fixtures/emit_asm/rdtsc.vtra" timestamp "taken from the reference table"
  both lanes "$ROOT/tests/vetrac/compl/lang/simd_ops.vtra" vector "split into smaller instructions"
  both wide "$ROOT/tests/vetrac/compl/lang/atomic_128.vtra" atomic_wide "done under a lock"
  both atomics "$ROOT/tests/vetrac/compl/lang/atomics.vtra" atomic_wide "done under a lock"
  both checked "$HERE/routines_checked.vtra" convert_checked "overflow check"
fi
# the lock of the atomic operations on the cores without an operating system masks the interrupts around itself
"$MVC" build --target=riscv32 --profile=kernel --emit-vbf -o "$S/as_riscv32.vbf" "$HERE/routines_atomic_small.vtra" > /dev/null 2>&1 \
  && "$PBC" emit-asm "$S/as_riscv32.vbf" --target riscv32 --refuse-direct=atomic_wide -o "$S/as_riscv32.s" > /dev/null 2>&1 \
  && grep -q "csrrci t0, mstatus, 8" "$S/as_riscv32.s" && grep -q "csrs mstatus" "$S/as_riscv32.s" && grep -q "vx_atomic_lock" "$S/as_riscv32.s" \
  && echo "ok  atomic lock on riscv32 masks the interrupts" || { echo "FAILED: atomic lock on riscv32"; rc=1; }
"$MVC" build --target=powerpc --profile=kernel --emit-vbf -o "$S/as_powerpc.vbf" "$HERE/routines_atomic_small.vtra" > /dev/null 2>&1 \
  && "$PBC" emit-asm "$S/as_powerpc.vbf" --target powerpc -o "$S/as_powerpc.s" > /dev/null 2>&1 \
  && grep -q "mfmsr" "$S/as_powerpc.s" && grep -q "mtmsr" "$S/as_powerpc.s" && grep -q "vx_atomic_lock" "$S/as_powerpc.s" \
  && echo "ok  atomic lock on powerpc masks the interrupts" || { echo "FAILED: atomic lock on powerpc"; rc=1; }
exit $rc
