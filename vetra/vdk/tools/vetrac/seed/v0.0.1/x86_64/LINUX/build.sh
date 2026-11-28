#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
V0_DIR="$DIR/../../../v0.0.0/x86_64/LINUX"
cd "$DIR"

cleanup() {
    rm -f seed0.o seed0 seed_v000 vetrac_v001_s1 vetrac_v001_s2 vetrac_v001_s3 smoke1 smoke1.vbf /tmp/vetra_e0814.vtra /tmp/vetra_e0814.out
}
trap cleanup EXIT

# 1. Build verified v0.0.0 self-hosted compiler (seed_v000)
as --64 "$V0_DIR/seed.s" -o seed0.o
ld seed0.o -o seed0
./seed0 "$V0_DIR/stage1.vtra" -o seed_v000

# 2. Bootstrap Stage-1 (v0.0.1) using v0.0.0 (retires seed.s & AST)
./seed_v000 vetrac1.vtra -o vetrac_v001_s1

# 3. Stage-1 Self-Hosting Triple Test (AST-free Streaming VBF)
./vetrac_v001_s1 vetrac1.vtra -o vetrac_v001_s2
./vetrac_v001_s2 vetrac1.vtra -o vetrac_v001_s3

H2="$(sha256sum vetrac_v001_s2 | awk '{print $1}')"
H3="$(sha256sum vetrac_v001_s3 | awk '{print $1}')"
echo "vetrac_v001_s2 sha256: $H2"
echo "vetrac_v001_s3 sha256: $H3"
if [ "$H2" != "$H3" ]; then
    echo "FAIL: Stage-1 Triple Test fixed-point mismatch!"
    exit 1
fi

# 4. Compile & execute L1 smoke1.vtra with vetrac_v001_s3
./vetrac_v001_s3 smoke1.vtra -o smoke1
set +e
./smoke1
RC=$?
set -e
echo "smoke1 exit code: $RC"
if [ "$RC" -ne 42 ]; then
    echo "FAIL: expected 42, got $RC"
    exit 1
fi

# 5. Emit & verify binary VBF stream (--emit-vbf) with $start/$end & VbfFastIndex
./vetrac_v001_s3 smoke1.vtra --emit-vbf smoke1.vbf
python3 - <<'PY'
import struct

data = open("smoke1.vbf", "rb").read()
magic, ver, wcnt, scnt, pcnt = struct.unpack("<4sIQQQ", data[:32])
assert magic == b"VBF1" and ver == 1, (magic, ver)
words = list(struct.unpack(f"<{wcnt}Q", data[32:32 + wcnt * 8]))
scop_off = 32 + wcnt * 8
scopes = [
    struct.unpack("<6I", data[scop_off + i * 24:scop_off + (i + 1) * 24])
    for i in range(scnt)
]
assert len(words) == wcnt and len(scopes) == scnt
c_0x84 = sum(1 for w in words if (w >> 56) == 0x84)
n_start = sum(1 for w in words if (w & 0xFFFFFFFF) == 0xFFFFFFFE)
n_end = sum(1 for w in words if (w & 0xFFFFFFFF) == 0xFFFFFFFF)
assert c_0x84 >= 5 and n_start == scnt and n_end == scnt, (c_0x84, n_start, n_end, scnt)
for idx, (spos, epos, parent, uid, kind, depth) in enumerate(scopes, 1):
    assert (words[spos] & 0xFFFFFFFF) == 0xFFFFFFFE
    assert (words[epos] & 0xFFFFFFFF) == 0xFFFFFFFF
    assert ((words[spos] >> 32) & 0x3FFFFF) == idx
    assert ((words[epos] >> 32) & 0x3FFFFF) == idx
print(f"VBF verified: words={wcnt}, scopes={scnt}, payloads={pcnt}, 0x84_containers={c_0x84}, balanced_$start/$end={n_start}")
PY

# 6. Negative E0814 test: $start / $end forbidden in .vtra source
echo '$fn: bad() -> int64 { $start; $ret 0; }' > /tmp/vetra_e0814.vtra
set +e
./vetrac_v001_s3 /tmp/vetra_e0814.vtra -o /tmp/vetra_e0814.out
NEG_RC=$?
set -e
if [ "$NEG_RC" -eq 0 ]; then
    echo "FAIL: expected E0814 rejection for \$start in .vtra source"
    exit 1
fi

echo "PASS: Vetra Stage-1 (v0.0.1) Streaming VBF Triple Test verified (sha256=$H3, smoke1=$RC, neg_rc=$NEG_RC)"

