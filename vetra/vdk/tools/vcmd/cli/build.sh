#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
V0_DIR="$DIR/../../vetrac/seed/v0.0.0/x86_64/LINUX"
V1_DIR="$DIR/../../vetrac/seed/v0.0.1/x86_64/LINUX"
V2_DIR="$DIR/../../vetrac/seed/v0.0.2/x86_64/LINUX"
cd "$DIR"

cleanup() {
    rm -f seed0.o seed0 seed_v000 vetrac_v001 vetrac_v002 \
          vetra s2_elf s2_from_vbf s2.vbf s2.dcvbf \
          /tmp/vetra_cli_neg.vtra /tmp/vetra_cli_neg.out
}
trap cleanup EXIT

# 1. Build verified Stage-2 (v0.0.2) compiler & compile ./vetra CLI binary
as --64 "$V0_DIR/seed.s" -o seed0.o
ld seed0.o -o seed0
./seed0 "$V0_DIR/stage1.vtra" -o seed_v000
./seed_v000 "$V1_DIR/vetrac1.vtra" -o vetrac_v001
./vetrac_v001 "$V2_DIR/vetrac2.vtra" -o vetrac_v002
./vetrac_v002 vetra.vtra -o vetra

# 2. vetra version
./vetra version

# 3. vetra compile <in.vtra> -o <out_elf>
./vetra compile "$V2_DIR/smoke2.vtra" -o s2_elf
set +e; ./s2_elf; RC_ELF=$?; set -e
echo "vetra compile -> ELF64 rc=$RC_ELF"
[ "$RC_ELF" -eq 42 ]

# 4. vetra compile --emit-vbf + vetra vbf verify + vetra compile --from-vbf
./vetra compile "$V2_DIR/smoke2.vtra" --emit-vbf s2.vbf
./vetra vbf verify s2.vbf
./vetra compile --from-vbf s2.vbf -o s2_from_vbf
set +e; ./s2_from_vbf; RC_FROM=$?; set -e
H_ELF="$(sha256sum s2_elf | awk '{print $1}')"
H_FROM="$(sha256sum s2_from_vbf | awk '{print $1}')"
echo "s2_elf=$H_ELF s2_from_vbf=$H_FROM (rc=$RC_FROM)"
[ "$RC_FROM" -eq 42 ] && [ "$H_ELF" = "$H_FROM" ]

# 5. vetra run (in-memory .vtra -> VBF -> Interpreter/Executor)
set +e; ./vetra run "$V2_DIR/smoke2.vtra"; RC_RUN=$?; set -e
echo "vetra run smoke2.vtra rc=$RC_RUN"
[ "$RC_RUN" -eq 42 ]

# 6. vetra exec (VBF1 & DCV1)
set +e; ./vetra exec s2.vbf; RC_EV=$?; set -e
./vetra compile "$V2_DIR/smoke2.vtra" --emit-dcvbf s2.dcvbf
set +e; ./vetra exec s2.dcvbf; RC_ED=$?; set -e
echo "vetra exec VBF1=$RC_EV DCV1=$RC_ED"
[ "$RC_EV" -eq 42 ] && [ "$RC_ED" -eq 42 ]

# 7. vetra debug --trace
set +e; ./vetra debug --trace "$V2_DIR/smoke2.vtra"; RC_DBG=$?; set -e
echo "vetra debug smoke2.vtra rc=$RC_DBG"
[ "$RC_DBG" -eq 42 ]

# 8. vetra run --max-steps=5 -> exit 124 (ERR_VBFX_STEP_LIMIT)
set +e; ./vetra run --max-steps=5 "$V2_DIR/smoke2.vtra"; RC_LIM=$?; set -e
echo "vetra run --max-steps=5 rc=$RC_LIM"
[ "$RC_LIM" -eq 124 ]

# 9. Negative E0814 test
echo '$fn: bad() -> int64 { $start; $ret 0; }' > /tmp/vetra_cli_neg.vtra
set +e; ./vetra compile /tmp/vetra_cli_neg.vtra -o /tmp/vetra_cli_neg.out; RC_NEG=$?; set -e
echo "vetra compile E0814 negative rc=$RC_NEG"
[ "$RC_NEG" -ne 0 ]

echo "PASS: End-to-End ./vetra CLI verified across compile, vbf verify, --from-vbf, run, exec, debug, --max-steps=124, and E0814!"

