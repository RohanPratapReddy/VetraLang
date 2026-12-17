#!/bin/sh
set -eu
if [ "$(uname -s)" != "FreeBSD" ] || [ "$(uname -m)" != "amd64" -a "$(uname -m)" != "x86_64" ]; then
    echo "Refusing to run FreeBSD x86_64 v0.0.2 bootstrap on $(uname -s)/$(uname -m)" >&2
    exit 1
fi
DIR="$(cd "$(dirname "$0")" && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')"
V0_DIR="$DIR/../../../v_0_0_0/x86_64/FREEBSD"
V1_DIR="$DIR/../../../v_0_0_1/x86_64/FREEBSD"
T="${TMPDIR:-/tmp}"
mkdir -p "$T"
cd "$DIR"
sh \"$(printf '%s' \"$DIR/assemble.sh\" | sed 's|^\(.*\)/vetra/vdk/|\1/.dmp/.scripts/vdk/|')\" "$DIR/vetrac2.vtra"
sh \"$(printf '%s' \"$V1_DIR/assemble.sh\" | sed 's|^\(.*\)/vetra/vdk/|\1/.dmp/.scripts/vdk/|')\" "$T/vetrac1_freebsd.vtra"
cleanup() { rm -f seed0.o seed0 seed_v000 vetrac_v001 vetrac_v002_s1 vetrac_v002_s2 vetrac_v002_s3 smoke2_direct smoke2_from_vbf smoke2_from_dcvbf smoke2.vbf smoke2.dcvbf "$T/vetrac1_freebsd.vtra"; }
trap cleanup EXIT
as --64 "$V0_DIR/seed.s" -o seed0.o
ld seed0.o -o seed0
./seed0 "$V0_DIR/stage1.vtra" -o seed_v000
./seed_v000 "$T/vetrac1_freebsd.vtra" -o vetrac_v001
./vetrac_v001 vetrac2.vtra -o vetrac_v002_s1
./vetrac_v002_s1 vetrac2.vtra -o vetrac_v002_s2
./vetrac_v002_s2 vetrac2.vtra -o vetrac_v002_s3
cmp vetrac_v002_s2 vetrac_v002_s3 || { echo "FAIL: v0.0.2 Triple Test mismatch"; exit 1; }
./vetrac_v002_s3 ../LINUX/smoke2.vtra -o smoke2_direct
./vetrac_v002_s3 ../LINUX/smoke2.vtra --emit-vbf smoke2.vbf
./vetrac_v002_s3 --from-vbf smoke2.vbf -o smoke2_from_vbf
./vetrac_v002_s3 ../LINUX/smoke2.vtra --emit-dcvbf smoke2.dcvbf
./vetrac_v002_s3 --from-vbf smoke2.dcvbf -o smoke2_from_dcvbf
cmp smoke2_direct smoke2_from_vbf && cmp smoke2_direct smoke2_from_dcvbf || { echo "FAIL: VBF/DCVBF round-trip mismatch"; exit 1; }
set +e; ./smoke2_direct; RC=$?; set -e
[ "$RC" -eq 42 ] || { echo "FAIL: smoke2 got $RC"; exit 1; }
echo "PASS: Vetra v0.0.2 FreeBSD x86_64 Triple Test verified"
