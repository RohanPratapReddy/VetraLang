#!/bin/sh
set -eu

DIR="$(cd "$(dirname "$0")" && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')"
T="${TMPDIR:-/root/.tmp}"
mkdir -p "$T"
NEG="$T/vetra_neg_seed_$$"
cd "$DIR"
./assemble.sh "$DIR/stage1.vtra"

cleanup() {
    rm -f seed.o seed stage1 stage2 stage3 smoke0 smoke3 stage4 bc_d bc_b bc_r bc_x.bc "$NEG.vtra" "$NEG.out"
}
trap cleanup EXIT

# 1. Build Stage-0 (GNU as + ld, zero libc)
as --64 seed.s -o seed.o
ld seed.o -o seed

# 2. Smoke test Stage-0
./seed smoke.vtra -o smoke0
set +e
./smoke0
RC0=$?
set -e
if [ "$RC0" -ne 42 ]; then
    echo "FAIL: Stage-0 smoke expected 42, got $RC0"
    exit 1
fi

# 3. Compile Stage-1 with Stage-0
./seed stage1.vtra -o stage1

# 4. Compile Stage-2 with Stage-1, and Stage-3 with Stage-2 (The Triple Test)
./stage1 stage1.vtra -o stage2
./stage2 stage1.vtra -o stage3
./stage3 stage1.vtra -o stage4

H2="$(sha256sum stage2 | awk '{print $1}')"
H3="$(sha256sum stage3 | awk '{print $1}')"
H4="$(sha256sum stage4 | awk '{print $1}')"
echo "stage2 sha256: $H2"
echo "stage3 sha256: $H3"
if [ "$H2" != "$H3" ] || [ "$H3" != "$H4" ]; then
    echo "FAIL: Triple Test fixed-point mismatch!"
    exit 1
fi

# 5. Smoke test Stage-3
./stage3 smoke.vtra -o smoke3
readelf -h smoke3 | grep -E "Class:|Machine:|Entry point"
set +e
./smoke3
RC3=$?
set -e
echo "stage3 smoke exit code: $RC3"
if [ "$RC3" -ne 42 ]; then
    echo "FAIL: Stage-3 smoke expected 42, got $RC3"
    exit 1
fi

# 5b. Bytecode path: direct == bytecode == bytecode round trip
./stage3 stage1.vtra --direct -o bc_d
./stage3 stage1.vtra -o bc_b --emit-bc bc_x.bc
./stage3 --from-bc bc_x.bc -o bc_r
cmp bc_d bc_b && cmp bc_b bc_r && cmp bc_b stage3 || { echo "FAIL: bytecode path differs from direct"; exit 1; }
echo "bytecode round trip identical"

# 6. Negative ERR_BOOT_001 test on Stage-3
echo '$fn: bad() -> int64 { $async; $ret 0; }' > "$NEG.vtra"
set +e
./stage3 "$NEG.vtra" -o "$NEG.out"
NEG_RC=$?
set -e
if [ "$NEG_RC" -eq 0 ]; then
    echo "FAIL: expected ERR_BOOT_001 rejection from Stage-3"
    exit 1
fi

echo "PASS: Vetra v0.0.0 Self-Hosting Triple Test verified (sha256=$H3, smoke0=$RC0, smoke3=$RC3, neg_rc=$NEG_RC)"
