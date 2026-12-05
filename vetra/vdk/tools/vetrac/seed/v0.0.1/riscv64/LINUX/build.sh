#!/bin/sh
# v0.0.1 on Linux RISC-V 64: a first stage -> the first stage rebuilds itself -> this stage, which then builds itself until the bytes stay the same.
# WRITTEN, NEVER RUN: no step of this chain has been executed on a RISC-V system.
# There is no RISC-V assembler seed (v0.0.0) yet. The chain starts from a first stage for RISC-V that another host made from the x86-64 chain:
#     stage1 stage1.vtra --target=riscv64 -o first
# where stage1.vtra is joined by v0.0.0/x86_64/LINUX/assemble.sh and stage1 is the first stage of that chain.
set -eu

DIR=$(cd "$(dirname "$0")" && pwd)
ONE=$DIR/../../../v0.0.0/x86_64/LINUX
X=$DIR/../../x86_64/LINUX
T=${TMPDIR:-/root/.tmp}
W=$T/vetra_seed1_riscv64_$$
FIRST=${1:?usage: build.sh first-stage-for-riscv64}

case $(uname -m) in
    riscv64) ;;
    *) echo "this chain runs on a Linux RISC-V 64 host" >&2; exit 2 ;;
esac

mkdir -p "$W"
trap 'rm -rf "$W"' EXIT

# 1. the first stage rebuilds itself
sh "$ONE/assemble.sh" "$W/stage1.vtra"
"$FIRST" "$W/stage1.vtra" --target=riscv64 -o "$W/stage2"
"$W/stage2" "$W/stage1.vtra" --target=riscv64 -o "$W/stage3"
cmp "$W/stage2" "$W/stage3" || { echo "FAIL: the first stage has no fixpoint"; exit 1; }

# 2. v0.0.1 built by the first stage, then by itself twice
sh "$DIR/assemble.sh" "$W/vetrac1.vtra"
"$W/stage3" "$W/vetrac1.vtra" --target=riscv64 -o "$W/s1"
"$W/s1" "$W/vetrac1.vtra" -o "$W/s2"
"$W/s2" "$W/vetrac1.vtra" -o "$W/s3"
cmp "$W/s2" "$W/s3" || { echo "FAIL: no fixpoint"; exit 1; }

# 3. the smoke program
"$W/s3" "$X/smoke1.vtra" -o "$W/smoke1"
RC=0
"$W/smoke1" || RC=$?
if [ "$RC" -ne 42 ]; then echo "FAIL: smoke expected 42, got $RC"; exit 1; fi

# 4. the stream alone gives the same bytes, for the smoke program and for the stage itself
"$W/s3" "$X/smoke1.vtra" -o "$W/direct" --emit-vbf "$W/smoke1.vbf"
"$W/s3" --from-vbf "$W/smoke1.vbf" -o "$W/replayed"
cmp "$W/direct" "$W/replayed" || { echo "FAIL: the stream of the smoke program gives other bytes"; exit 1; }
"$W/s3" "$W/vetrac1.vtra" -o "$W/self_direct" --emit-vbf "$W/self.vbf"
"$W/s3" --from-vbf "$W/self.vbf" -o "$W/self_replayed"
cmp "$W/self_direct" "$W/self_replayed" && cmp "$W/self_replayed" "$W/s3" || { echo "FAIL: the stream of the stage gives other bytes"; exit 1; }

# 5. a forbidden construct is refused
printf '$fn: bad() -> int64 { $start; $ret 0; }\n' > "$W/bad.vtra"
if "$W/s3" "$W/bad.vtra" -o "$W/bad"; then echo "FAIL: expected a refusal"; exit 1; fi

echo "PASS: v0.0.1 on Linux RISC-V 64 reached its fixpoint"
