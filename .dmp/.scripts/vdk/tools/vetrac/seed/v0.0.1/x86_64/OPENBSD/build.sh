#!/bin/sh
set -eu
if [ "$(uname -s)" != "OpenBSD" ] || [ "$(uname -m)" != "amd64" -a "$(uname -m)" != "x86_64" ]; then
    echo "Refusing to run OpenBSD x86_64 v0.0.1 bootstrap on $(uname -s)/$(uname -m)" >&2
    exit 1
fi
DIR="$(cd "$(dirname "$0")" && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')"
V0_DIR="$DIR/../../../v_0_0_0/x86_64/OPENBSD"
T="${TMPDIR:-/tmp}"
mkdir -p "$T"
cd "$DIR"
sh \"$(printf '%s' \"$DIR/assemble.sh\" | sed 's|^\(.*\)/vetra/vdk/|\1/.dmp/.scripts/vdk/|')\" "$T/vetrac1_openbsd.vtra"
cleanup() { rm -f seed0.o seed0 seed_v000 vetrac_v001_s1 vetrac_v001_s2 vetrac_v001_s3 smoke1 smoke1.vbf smoke1_direct smoke1_from_vbf "$T/vetrac1_openbsd.vtra"; }
trap cleanup EXIT
as --64 "$V0_DIR/seed.s" -o seed0.o
ld seed0.o -o seed0
./seed0 "$V0_DIR/stage1.vtra" -o seed_v000
./seed_v000 "$T/vetrac1_openbsd.vtra" -o vetrac_v001_s1
./vetrac_v001_s1 "$T/vetrac1_openbsd.vtra" -o vetrac_v001_s2
./vetrac_v001_s2 "$T/vetrac1_openbsd.vtra" -o vetrac_v001_s3
cmp vetrac_v001_s2 vetrac_v001_s3 || { echo "FAIL: v0.0.1 Triple Test mismatch"; exit 1; }
./vetrac_v001_s3 ../LINUX/smoke1.vtra -o smoke1_direct --emit-vbf smoke1.vbf
./vetrac_v001_s3 --from-vbf smoke1.vbf -o smoke1_from_vbf
cmp smoke1_direct smoke1_from_vbf || { echo "FAIL: from-vbf mismatch"; exit 1; }
set +e; ./smoke1_direct; RC=$?; set -e
[ "$RC" -eq 42 ] || { echo "FAIL: smoke1 got $RC"; exit 1; }
echo "PASS: Vetra v0.0.1 OpenBSD x86_64 Triple Test verified"
