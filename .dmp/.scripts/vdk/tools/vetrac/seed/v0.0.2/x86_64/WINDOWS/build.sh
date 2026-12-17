#!/bin/sh
# MSYS2 / Git Bash native Windows x86_64 v0.0.2 bootstrap script.
set -eu
case "$(uname -s)" in
    MINGW*|MSYS*|CYGWIN*|Windows_NT) ;;
    *)
        echo "Refusing to run Windows x86_64 v0.0.2 bootstrap on $(uname -s)/$(uname -m)" >&2
        exit 1
        ;;
esac
DIR="$(cd "$(dirname "$0")" && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')"
V0_DIR="$DIR/../../../v_0_0_0/x86_64/WINDOWS"
V1_DIR="$DIR/../../../v_0_0_1/x86_64/WINDOWS"
T="${TMPDIR:-/tmp}"
mkdir -p "$T"
cd "$DIR"
sh \"$(printf '%s' \"$DIR/assemble.sh\" | sed 's|^\(.*\)/vetra/vdk/|\1/.dmp/.scripts/vdk/|')\" "$DIR/vetrac2.vtra"
sh \"$(printf '%s' \"$V1_DIR/assemble.sh\" | sed 's|^\(.*\)/vetra/vdk/|\1/.dmp/.scripts/vdk/|')\" "$T/vetrac1_windows.vtra"
cleanup() { rm -f seed0.obj seed0.exe seed_v000.exe vetrac_v001.exe vetrac_v002_s1.exe vetrac_v002_s2.exe vetrac_v002_s3.exe smoke2_direct.exe smoke2_from_vbf.exe smoke2_from_dcvbf.exe smoke2.vbf smoke2.dcvbf "$T/vetrac1_windows.vtra"; }
trap cleanup EXIT
if [ ! -f "$V0_DIR/seed.s" ] || [ ! -f "$V0_DIR/stage1.vtra" ]; then
    echo "Missing v0.0.0 Windows x86_64 seed in $V0_DIR" >&2
    exit 1
fi
as --64 "$V0_DIR/seed.s" -o seed0.obj
ld seed0.obj -lkernel32 -o seed0.exe
./seed0.exe "$V0_DIR/stage1.vtra" -o seed_v000.exe
./seed_v000.exe "$T/vetrac1_windows.vtra" -o vetrac_v001.exe
./vetrac_v001.exe vetrac2.vtra -o vetrac_v002_s1.exe
./vetrac_v002_s1.exe vetrac2.vtra -o vetrac_v002_s2.exe
./vetrac_v002_s2.exe vetrac2.vtra -o vetrac_v002_s3.exe
cmp vetrac_v002_s2.exe vetrac_v002_s3.exe || { echo "FAIL: v0.0.2 Triple Test mismatch"; exit 1; }
./vetrac_v002_s3.exe ../LINUX/smoke2.vtra -o smoke2_direct.exe
./vetrac_v002_s3.exe ../LINUX/smoke2.vtra --emit-vbf smoke2.vbf
./vetrac_v002_s3.exe --from-vbf smoke2.vbf -o smoke2_from_vbf.exe
./vetrac_v002_s3.exe ../LINUX/smoke2.vtra --emit-dcvbf smoke2.dcvbf
./vetrac_v002_s3.exe --from-vbf smoke2.dcvbf -o smoke2_from_dcvbf.exe
cmp smoke2_direct.exe smoke2_from_vbf.exe && cmp smoke2_direct.exe smoke2_from_dcvbf.exe || { echo "FAIL: VBF/DCVBF round-trip mismatch"; exit 1; }
set +e; ./smoke2_direct.exe; RC=$?; set -e
[ "$RC" -eq 42 ] || { echo "FAIL: smoke2 got $RC"; exit 1; }
echo "PASS: Vetra v0.0.2 Windows x86_64 Triple Test verified"
