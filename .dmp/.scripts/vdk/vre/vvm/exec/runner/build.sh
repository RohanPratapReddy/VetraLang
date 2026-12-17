#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')"
V0_DIR="$DIR/../../../../tools/vetrac/seed/v_0_0_0/x86_64/LINUX"
V1_DIR="$DIR/../../../../tools/vetrac/seed/v_0_0_1/x86_64/LINUX"
V2_DIR="$DIR/../../../../tools/vetrac/seed/v_0_0_2/x86_64/LINUX"
cd "$DIR"

cleanup() {
    rm -f seed0.o seed0 seed_v000 vetrac_v001 vetrac_v002 \
          vbf_run smoke2_native smoke2.vbf smoke2.dcvbf
}
trap cleanup EXIT

# 1. Build verified Stage-2 (v0.0.2) compiler
as --64 "$V0_DIR/seed.s" -o seed0.o
ld seed0.o -o seed0
./seed0 "$V0_DIR/stage1.vtra" -o seed_v000
./seed_v000 "$V1_DIR/vetrac1.vtra" -o vetrac_v001
./vetrac_v001 "$V2_DIR/vetrac2.vtra" -o vetrac_v002

# 2. Compile vbf_run.vtra natively to Linux x86_64 ELF64
./vetrac_v002 vbf_run.vtra -o vbf_run

# 3. Compile smoke2.vtra to native ELF64, VBF1, and DCV1
./vetrac_v002 "$V2_DIR/smoke2.vtra" -o smoke2_native
./vetrac_v002 "$V2_DIR/smoke2.vtra" --emit-vbf smoke2.vbf
./vetrac_v002 "$V2_DIR/smoke2.vtra" --emit-dcvbf smoke2.dcvbf

# 4. Differential Equivalence Gate: Native == VBF1 Interpreter == DCV1 Interpreter
set +e
./smoke2_native
RC_NAT=$?
./vbf_run smoke2.vbf
RC_VBF=$?
./vbf_run smoke2.dcvbf
RC_DCV=$?
./vbf_run --mode=auto --trace smoke2.vbf
RC_TRC=$?
set -e

echo "smoke2_native=$RC_NAT vbf_run(VBF1)=$RC_VBF vbf_run(DCV1)=$RC_DCV trace=$RC_TRC"
if [ "$RC_NAT" -ne 42 ] || [ "$RC_VBF" -ne 42 ] || [ "$RC_DCV" -ne 42 ] || [ "$RC_TRC" -ne 42 ]; then
    echo "FAIL: differential equivalence gate failed!"
    exit 1
fi

# 5. Step Budget Gate (VVM-38: --max-steps=5 -> exit 124 ERR_VBFX_STEP_LIMIT)
set +e
./vbf_run --max-steps=5 smoke2.vbf
RC_LIM=$?
set -e
echo "max-steps=5 exit code: $RC_LIM"
if [ "$RC_LIM" -ne 124 ]; then
    echo "FAIL: expected exit code 124 (ERR_VBFX_STEP_LIMIT), got $RC_LIM"
    exit 1
fi

echo "PASS: End-to-End Executor & VBF/DCVBF Interpreter verified (native=42, vbf=42, dcvbf=42, step_limit=124)"
