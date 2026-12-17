#!/bin/sh
# v0.0.2 on Linux RISC-V 64: assembler seed -> first stage (fixpoint) -> v0.0.1 -> this stage, which then builds itself until the bytes
# stay the same.
# Run under emulation only: this chain passed under qemu-user with cross binutils (as, ld) on an x86-64 runner of GitHub (2026-12-05, run
# 47546891525). It has not been run on RISC-V hardware.
# An argument names a first stage for RISC-V that another host made; see v_0_0_1/riscv64/LINUX/build.sh.
set -eu

DIR=$(cd "$(dirname "$0")" && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')
ONE=$DIR/../../../v_0_0_0/x86_64/LINUX
V1=$DIR/../../../v_0_0_1/riscv64/LINUX
X=$DIR/../../x86_64/LINUX
T=${TMPDIR:-/root/.tmp}
W=$T/vetra_seed2_riscv64_$$
ZERO=$DIR/../../../v_0_0_0/riscv64/LINUX
FIRST=${1:-}

case $(uname -m) in
    riscv64) ;;
    *) echo "this chain runs on a Linux RISC-V 64 host" >&2; exit 2 ;;
esac

mkdir -p "$W"
trap 'rm -rf "$W"' EXIT

# 1. the first stage and v0.0.1
sh \"$(printf '%s' \"$ONE/assemble.sh\" | sed 's|^\(.*\)/vetra/vdk/|\1/.dmp/.scripts/vdk/|')\" "$W/stage1.vtra"
if [ -z "$FIRST" ]; then
    as -march=rv64im -mno-relax -I "$ZERO" "$ZERO/seed.s" -o "$W/seed.o"
    ld --no-relax "$W/seed.o" -o "$W/seed"
    "$W/seed" "$W/stage1.vtra" -o "$W/stage1"
    FIRST=$W/stage1
fi
"$FIRST" "$W/stage1.vtra" --target=riscv64 -o "$W/stage2"
"$W/stage2" "$W/stage1.vtra" --target=riscv64 -o "$W/stage3"
sh \"$(printf '%s' \"$V1/assemble.sh\" | sed 's|^\(.*\)/vetra/vdk/|\1/.dmp/.scripts/vdk/|')\" "$W/vetrac1.vtra"
"$W/stage3" "$W/vetrac1.vtra" --target=riscv64 -o "$W/v1"

# 2. v0.0.2 built by v0.0.1, then by itself twice
sh \"$(printf '%s' \"$DIR/assemble.sh\" | sed 's|^\(.*\)/vetra/vdk/|\1/.dmp/.scripts/vdk/|')\" "$W/vetrac2.vtra"
"$W/v1" "$W/vetrac2.vtra" -o "$W/s1"
"$W/s1" "$W/vetrac2.vtra" -o "$W/s2"
"$W/s2" "$W/vetrac2.vtra" -o "$W/s3"
cmp "$W/s2" "$W/s3" || { echo "FAIL: no fixpoint"; exit 1; }

# 3. the smoke program, directly and through both stream forms, with the same bytes
"$W/s3" "$X/smoke2.vtra" -o "$W/direct"
RC=0
"$W/direct" || RC=$?
if [ "$RC" -ne 42 ]; then echo "FAIL: smoke expected 42, got $RC"; exit 1; fi
"$W/s3" "$X/smoke2.vtra" --emit-vbf "$W/smoke2.vbf"
"$W/s3" --from-vbf "$W/smoke2.vbf" -o "$W/from_vbf"
cmp "$W/direct" "$W/from_vbf" || { echo "FAIL: the stream gives other bytes"; exit 1; }
"$W/s3" "$X/smoke2.vtra" --emit-dcvbf "$W/smoke2.dcvbf"
"$W/s3" --from-vbf "$W/smoke2.dcvbf" -o "$W/from_dcvbf"
cmp "$W/direct" "$W/from_dcvbf" || { echo "FAIL: the recovery stream gives other bytes"; exit 1; }

# 4. a forbidden construct and a cycle of imports are refused
printf '$fn: bad() -> int64 { $start; $ret 0; }\n' > "$W/bad.vtra"
if "$W/s3" "$W/bad.vtra" -o "$W/bad"; then echo "FAIL: expected a refusal"; exit 1; fi
printf '$import: ./cyc_b; $fn: main() -> int64 { $ret 0; }\n' > "$W/cyc_a.vtra"
printf '$import: ./cyc_a;\n' > "$W/cyc_b.vtra"
if "$W/s3" "$W/cyc_a.vtra" -o "$W/cyc"; then echo "FAIL: expected a refusal of the cycle"; exit 1; fi

echo "PASS: v0.0.2 on Linux RISC-V 64 reached its fixpoint"
