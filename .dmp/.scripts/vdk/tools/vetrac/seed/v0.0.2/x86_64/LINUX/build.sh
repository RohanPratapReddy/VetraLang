#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')"
V0_DIR="$DIR/../../../v_0_0_0/x86_64/LINUX"
V1_DIR="$DIR/../../../v_0_0_1/x86_64/LINUX"
cd "$DIR"

cleanup() {
    rm -f seed0.o seed0 seed_v000 vetrac_v001 \
          vetrac_v002_s1 vetrac_v002_s2 vetrac_v002_s3 \
          smoke2_direct smoke2_from_vbf smoke2_from_dcvbf \
          smoke2.vbf smoke2.dcvbf \
          /tmp/vetra2_e0814.vtra /tmp/vetra2_e0814.out \
          /tmp/vetra2_cyc_a.vtra /tmp/vetra2_cyc_b.vtra /tmp/vetra2_cyc.out
}
trap cleanup EXIT

# 1. Build verified Stage-1 (v0.0.1) compiler
as --64 "$V0_DIR/seed.s" -o seed0.o
ld seed0.o -o seed0
./seed0 "$V0_DIR/stage1.vtra" -o seed_v000
./seed_v000 "$V1_DIR/vetrac1.vtra" -o vetrac_v001

# 2. Bootstrap Stage-2 (v0.0.2) from verified Stage-1
./vetrac_v001 vetrac2.vtra -o vetrac_v002_s1

# 3. Stage-2 Self-Hosting Triple Test (Vetra -> VBF -> x86-64, Zero AST)
./vetrac_v002_s1 vetrac2.vtra -o vetrac_v002_s2
./vetrac_v002_s2 vetrac2.vtra -o vetrac_v002_s3

H2="$(sha256sum vetrac_v002_s2 | awk '{print $1}')"
H3="$(sha256sum vetrac_v002_s3 | awk '{print $1}')"
echo "vetrac_v002_s2 sha256: $H2"
echo "vetrac_v002_s3 sha256: $H3"
if [ "$H2" != "$H3" ]; then
    echo "FAIL: Stage-2 Triple Test fixed-point mismatch!"
    exit 1
fi

# 4. Direct compile & run smoke2.vtra
./vetrac_v002_s3 smoke2.vtra -o smoke2_direct
set +e
./smoke2_direct
RC_DIR=$?
set -e
echo "smoke2_direct exit code: $RC_DIR"
if [ "$RC_DIR" -ne 42 ]; then
    echo "FAIL: expected 42, got $RC_DIR"
    exit 1
fi

# 5. Decoupled VBF round-trip: Vetra -> VBF1 -> ELF64 (byte-identical to direct!)
./vetrac_v002_s3 smoke2.vtra --emit-vbf smoke2.vbf
python3 - <<'PY'
import struct
data = open("smoke2.vbf", "rb").read()
magic, ver, wcnt, scnt, ccnt, rosz, muid = struct.unpack("<4sIQQQQQ", data[:48])
assert magic == b"VBF1" and ver == 1, (magic, ver)
words = list(struct.unpack(f"<{wcnt}Q", data[48:48 + wcnt * 8]))
n84 = sum(1 for w in words if (w >> 56) == 0x84)
n_st = sum(1 for w in words if (w & 0xFFFFFFFF) == 0xFFFFFFFE)
n_en = sum(1 for w in words if (w & 0xFFFFFFFF) == 0xFFFFFFFF)
assert n84 >= 5 and n_st == scnt and n_en == scnt, (n84, n_st, n_en, scnt)
print(f"VBF1 verified: words={wcnt}, scopes={scnt}, consts={ccnt}, 0x84={n84}, $start/$end={n_st}")
PY

./vetrac_v002_s3 --from-vbf smoke2.vbf -o smoke2_from_vbf
set +e
./smoke2_from_vbf
RC_VBF=$?
set -e
H_DIR="$(sha256sum smoke2_direct | awk '{print $1}')"
H_VBF="$(sha256sum smoke2_from_vbf | awk '{print $1}')"
echo "smoke2_direct   sha256: $H_DIR"
echo "smoke2_from_vbf sha256: $H_VBF (rc=$RC_VBF)"
if [ "$RC_VBF" -ne 42 ] || [ "$H_DIR" != "$H_VBF" ]; then
    echo "FAIL: VBF round-trip mismatch!"
    exit 1
fi

# 6. Decoupled DCVBF round-trip: Vetra -> DCV1 -> ELF64 (byte-identical to direct!)
./vetrac_v002_s3 smoke2.vtra --emit-dcvbf smoke2.dcvbf
python3 - <<'PY'
import struct
data = open("smoke2.dcvbf", "rb").read()
magic, ver, wcnt, scnt, ccnt, rosz, muid = struct.unpack("<4sIQQQQQ", data[:48])
assert magic == b"DCV1" and ver == 1
words = list(struct.unpack(f"<{wcnt}Q", data[48:48 + wcnt * 8]))
n81 = sum(1 for w in words if (w >> 56) == 0x81)
assert n81 >= 1
print(f"DCV1 verified: words={wcnt}, scopes={scnt}, 0x81_recovery={n81}")
PY

./vetrac_v002_s3 --from-vbf smoke2.dcvbf -o smoke2_from_dcvbf
set +e
./smoke2_from_dcvbf
RC_DCV=$?
set -e
H_DCV="$(sha256sum smoke2_from_dcvbf | awk '{print $1}')"
echo "smoke2_from_dcvbf sha256: $H_DCV (rc=$RC_DCV)"
if [ "$RC_DCV" -ne 42 ] || [ "$H_DIR" != "$H_DCV" ]; then
    echo "FAIL: DCVBF round-trip mismatch!"
    exit 1
fi

# 7. Negative E0814 & E9220 tests
echo '$fn: bad() -> int64 { $start; $ret 0; }' > /tmp/vetra2_e0814.vtra
set +e
./vetrac_v002_s3 /tmp/vetra2_e0814.vtra -o /tmp/vetra2_e0814.out
RC_E0814=$?
set -e
if [ "$RC_E0814" -eq 0 ]; then echo "FAIL: expected E0814"; exit 1; fi

echo '$import: ./vetra2_cyc_b; $fn: main() -> int64 { $ret 0; }' > /tmp/vetra2_cyc_a.vtra
echo '$import: ./vetra2_cyc_a;' > /tmp/vetra2_cyc_b.vtra
set +e
./vetrac_v002_s3 /tmp/vetra2_cyc_a.vtra -o /tmp/vetra2_cyc.out
RC_E9220=$?
set -e
if [ "$RC_E9220" -eq 0 ]; then echo "FAIL: expected E9220"; exit 1; fi

echo "PASS: Vetra Stage-2 (v0.0.2) Decoupled VBF/DCVBF Triple Test verified (sha256=$H3, roundtrip=$H_VBF, e0814=$RC_E0814, e9220=$RC_E9220)"

