#!/bin/sh
# v0.0.1 on Linux AArch64: assembler seed -> first stage (fixpoint) -> this stage, which then builds itself until the bytes stay the same.
# Run: this chain reached its fixpoint on a native ARM64 Linux runner of GitHub (2026-12-05, run 47546891525); nothing beyond that is tested.
set -eu

DIR=$(cd "$(dirname "$0")" && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')
ONE=$DIR/../../../v_0_0_0/x86_64/LINUX
ZERO=$DIR/../../../v_0_0_0/aarch64/LINUX
X=$DIR/../../x86_64/LINUX
T=${TMPDIR:-/root/.tmp}
W=$T/vetra_seed1_aarch64_$$

case $(uname -m) in
    aarch64 | arm64) ;;
    *) echo "this chain runs on a Linux AArch64 host" >&2; exit 2 ;;
esac

mkdir -p "$W"
trap 'rm -rf "$W"' EXIT

# 1. v0.0.0: the assembler seed, the first stage, the first stage built by itself
sh \"$(printf '%s' \"$ONE/assemble.sh\" | sed 's|^\(.*\)/vetra/vdk/|\1/.dmp/.scripts/vdk/|')\" "$W/stage1.vtra"
as -I "$ZERO" "$ZERO/seed.s" -o "$W/seed.o"
ld "$W/seed.o" -o "$W/seed"
"$W/seed" "$W/stage1.vtra" -o "$W/stage1"
"$W/stage1" "$W/stage1.vtra" --target=aarch64 -o "$W/stage2"
"$W/stage2" "$W/stage1.vtra" --target=aarch64 -o "$W/stage3"

# 2. v0.0.1 built by the first stage, then by itself twice
sh \"$(printf '%s' \"$DIR/assemble.sh\" | sed 's|^\(.*\)/vetra/vdk/|\1/.dmp/.scripts/vdk/|')\" "$W/vetrac1.vtra"
"$W/stage3" "$W/vetrac1.vtra" --target=aarch64 -o "$W/s1"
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

echo "PASS: v0.0.1 on Linux AArch64 reached its fixpoint"
