#!/bin/sh
# v0.0.0 on Linux RISC-V 64: assembler seed -> first stage -> the first stage rebuilds itself until the bytes stay the same.
# Run under emulation only: this chain passed under qemu-user with cross binutils (as, ld) on an x86-64 runner of GitHub (2026-12-05, run
# 47546891525). It has not been run on RISC-V hardware.
# The first stage is the one source of the x86-64 chain (../../x86_64/LINUX/parts); it writes RISC-V code with --target=riscv64,
# so every invocation here names that target. The direct output form of the first stage is x86-64 only and is not part of this chain.
set -eu

DIR=$(cd "$(dirname "$0")" && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')
ONE=$DIR/../../x86_64/LINUX
T=${TMPDIR:-/root/.tmp}
W=$T/vetra_seed_riscv64_$$

case $(uname -m) in
    riscv64) ;;
    *) echo "this chain runs on a Linux RISC-V 64 host" >&2; exit 2 ;;
esac

mkdir -p "$W"
trap 'rm -rf "$W"' EXIT

sh \"$(printf '%s' \"$ONE/assemble.sh\" | sed 's|^\(.*\)/vetra/vdk/|\1/.dmp/.scripts/vdk/|')\" "$W/stage1.vtra"

# 1. the assembler seed (GNU as and ld, no C library; no relaxation, the global pointer is not set)
as -march=rv64im -mno-relax -I "$DIR" "$DIR/seed.s" -o "$W/seed.o"
ld --no-relax "$W/seed.o" -o "$W/seed"

# 2. the seed compiles the smoke program
"$W/seed" "$ONE/smoke.vtra" -o "$W/smoke0"
RC=0
"$W/smoke0" || RC=$?
if [ "$RC" -ne 42 ]; then echo "FAIL: seed smoke expected 42, got $RC"; exit 1; fi

# 3. the seed compiles the first stage, the first stage compiles itself, three more times
"$W/seed" "$W/stage1.vtra" -o "$W/stage1"
"$W/stage1" "$W/stage1.vtra" --target=riscv64 -o "$W/stage2"
"$W/stage2" "$W/stage1.vtra" --target=riscv64 -o "$W/stage3"
"$W/stage3" "$W/stage1.vtra" --target=riscv64 -o "$W/stage4"
cmp "$W/stage2" "$W/stage3" && cmp "$W/stage3" "$W/stage4" || { echo "FAIL: no fixpoint"; exit 1; }

# 4. the smoke program through the rebuilt stage
"$W/stage3" "$ONE/smoke.vtra" --target=riscv64 -o "$W/smoke3"
RC=0
"$W/smoke3" || RC=$?
if [ "$RC" -ne 42 ]; then echo "FAIL: stage smoke expected 42, got $RC"; exit 1; fi

# 5. the bytecode path gives the same bytes
"$W/stage3" "$W/stage1.vtra" --target=riscv64 -o "$W/direct" --emit-bc "$W/stage1.bc"
"$W/stage3" --from-bc "$W/stage1.bc" --target=riscv64 -o "$W/replayed"
cmp "$W/direct" "$W/replayed" && cmp "$W/direct" "$W/stage3" || { echo "FAIL: the bytecode path differs"; exit 1; }

# 6. a forbidden construct is refused by the rebuilt stage
printf '$fn: bad() -> int64 { $async; $ret 0; }\n' > "$W/bad.vtra"
if "$W/stage3" "$W/bad.vtra" --target=riscv64 -o "$W/bad"; then echo "FAIL: expected a refusal"; exit 1; fi

echo "PASS: v0.0.0 on Linux RISC-V 64 reached its fixpoint"
