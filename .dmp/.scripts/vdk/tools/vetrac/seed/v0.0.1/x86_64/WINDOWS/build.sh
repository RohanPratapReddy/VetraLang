#!/bin/sh
# MSYS2 / Git Bash native Windows x86_64 v0.0.1 bootstrap script.
set -eu
case "$(uname -s)" in
    MINGW*|MSYS*|CYGWIN*|Windows_NT) ;;
    *)
        echo "Refusing to run Windows x86_64 v0.0.1 bootstrap on $(uname -s)/$(uname -m)" >&2
        exit 1
        ;;
esac
DIR="$(cd "$(dirname "$0")" && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')"
V0_DIR="$DIR/../../../v_0_0_0/x86_64/WINDOWS"
T="${TMPDIR:-/tmp}"
mkdir -p "$T"
cd "$DIR"
sh \"$(printf '%s' \"$DIR/assemble.sh\" | sed 's|^\(.*\)/vetra/vdk/|\1/.dmp/.scripts/vdk/|')\" "$T/vetrac1_windows.vtra"
cleanup() { rm -f seed0.obj seed0.exe seed_v000.exe vetrac_v001_s1.exe vetrac_v001_s2.exe vetrac_v001_s3.exe smoke1.vbf smoke1_direct.exe smoke1_from_vbf.exe "$T/vetrac1_windows.vtra"; }
trap cleanup EXIT
if [ ! -f "$V0_DIR/seed.s" ] || [ ! -f "$V0_DIR/stage1.vtra" ]; then
    echo "Missing v0.0.0 Windows x86_64 seed in $V0_DIR" >&2
    exit 1
fi
as --64 "$V0_DIR/seed.s" -o seed0.obj
ld seed0.obj -lkernel32 -o seed0.exe
./seed0.exe "$V0_DIR/stage1.vtra" -o seed_v000.exe
./seed_v000.exe "$T/vetrac1_windows.vtra" -o vetrac_v001_s1.exe
./vetrac_v001_s1.exe "$T/vetrac1_windows.vtra" -o vetrac_v001_s2.exe
./vetrac_v001_s2.exe "$T/vetrac1_windows.vtra" -o vetrac_v001_s3.exe
cmp vetrac_v001_s2.exe vetrac_v001_s3.exe || { echo "FAIL: v0.0.1 Triple Test mismatch"; exit 1; }
./vetrac_v001_s3.exe ../LINUX/smoke1.vtra -o smoke1_direct.exe --emit-vbf smoke1.vbf
./vetrac_v001_s3.exe --from-vbf smoke1.vbf -o smoke1_from_vbf.exe
cmp smoke1_direct.exe smoke1_from_vbf.exe || { echo "FAIL: from-vbf mismatch"; exit 1; }
set +e; ./smoke1_direct.exe; RC=$?; set -e
[ "$RC" -eq 42 ] || { echo "FAIL: smoke1 got $RC"; exit 1; }
echo "PASS: Vetra v0.0.1 Windows x86_64 Triple Test verified"
