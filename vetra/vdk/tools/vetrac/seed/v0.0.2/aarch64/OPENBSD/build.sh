#!/bin/sh
set -eu
if [ "$(uname -s)" != "OpenBSD" ]; then
    echo "Refusing to run OpenBSD AArch64 v0.0.2 bootstrap on $(uname -s)/$(uname -m)" >&2
    exit 1
fi
case $(uname -m) in
    aarch64 | arm64 | evbarm) ;;
    *) echo "Refusing to run OpenBSD AArch64 v0.0.2 bootstrap on $(uname -s)/$(uname -m)" >&2; exit 1 ;;
esac
DIR="$(cd "$(dirname "$0")" && pwd)"
V0_DIR="$DIR/../../../v0.0.0/aarch64/OPENBSD"
V1_DIR="$DIR/../../../v0.0.1/aarch64/OPENBSD"
X="$DIR/../../x86_64/LINUX"
T="${TMPDIR:-/tmp}"
W="$T/vetra_seed2_aarch64_openbsd_$$"
mkdir -p "$W"
trap 'rm -rf "$W"' EXIT
sh "$V0_DIR/assemble.sh" "$W/stage1.vtra"
cc -c "$V0_DIR/seed.s" -o "$W/seed0.o" 2>/dev/null || as "$V0_DIR/seed.s" -o "$W/seed0.o"
ld "$W/seed0.o" -o "$W/seed0"
"$W/seed0" "$W/stage1.vtra" -o "$W/stage1"
"$W/stage1" "$W/stage1.vtra" --target=aarch64 -o "$W/stage2"
"$W/stage2" "$W/stage1.vtra" --target=aarch64 -o "$W/stage3"
sh "$V1_DIR/assemble.sh" "$W/vetrac1.vtra"
"$W/stage3" "$W/vetrac1.vtra" --target=aarch64 -o "$W/v1"
sh "$DIR/assemble.sh" "$DIR/vetrac2.vtra"
"$W/v1" "$DIR/vetrac2.vtra" -o "$W/s1"
"$W/s1" "$DIR/vetrac2.vtra" -o "$W/s2"
"$W/s2" "$DIR/vetrac2.vtra" -o "$W/s3"
cmp "$W/s2" "$W/s3" || { echo "FAIL: v0.0.2 Triple Test mismatch"; exit 1; }
"$W/s3" "$X/smoke2.vtra" -o "$W/direct"
set +e; "$W/direct"; RC=$?; set -e
[ "$RC" -eq 42 ] || { echo "FAIL: smoke2 got $RC"; exit 1; }
"$W/s3" "$X/smoke2.vtra" --emit-vbf "$W/smoke2.vbf"
"$W/s3" --from-vbf "$W/smoke2.vbf" -o "$W/from_vbf"
cmp "$W/direct" "$W/from_vbf" || { echo "FAIL: VBF round-trip mismatch"; exit 1; }
"$W/s3" "$X/smoke2.vtra" --emit-dcvbf "$W/smoke2.dcvbf"
"$W/s3" --from-vbf "$W/smoke2.dcvbf" -o "$W/from_dcvbf"
cmp "$W/direct" "$W/from_dcvbf" || { echo "FAIL: DCVBF round-trip mismatch"; exit 1; }
echo "PASS: Vetra v0.0.2 OpenBSD AArch64 Triple Test verified"
