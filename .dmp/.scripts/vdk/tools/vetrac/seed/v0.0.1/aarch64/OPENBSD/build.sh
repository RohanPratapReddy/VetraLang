#!/bin/sh
set -eu
if [ "$(uname -s)" != "OpenBSD" ]; then
    echo "Refusing to run OpenBSD AArch64 v0.0.1 bootstrap on $(uname -s)/$(uname -m)" >&2
    exit 1
fi
case $(uname -m) in
    aarch64 | arm64 | evbarm) ;;
    *) echo "Refusing to run OpenBSD AArch64 v0.0.1 bootstrap on $(uname -s)/$(uname -m)" >&2; exit 1 ;;
esac
DIR="$(cd "$(dirname "$0")" && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')"
V0_DIR="$DIR/../../../v_0_0_0/aarch64/OPENBSD"
X="$DIR/../../x86_64/LINUX"
T="${TMPDIR:-/tmp}"
W="$T/vetra_seed1_aarch64_openbsd_$$"
mkdir -p "$W"
trap 'rm -rf "$W"' EXIT
sh \"$(printf '%s' \"$V0_DIR/assemble.sh\" | sed 's|^\(.*\)/vetra/vdk/|\1/.dmp/.scripts/vdk/|')\" "$W/stage1.vtra"
cc -c "$V0_DIR/seed.s" -o "$W/seed0.o" 2>/dev/null || as "$V0_DIR/seed.s" -o "$W/seed0.o"
ld "$W/seed0.o" -o "$W/seed0"
"$W/seed0" "$W/stage1.vtra" -o "$W/stage1"
"$W/stage1" "$W/stage1.vtra" --target=aarch64 -o "$W/stage2"
"$W/stage2" "$W/stage1.vtra" --target=aarch64 -o "$W/stage3"
sh \"$(printf '%s' \"$DIR/assemble.sh\" | sed 's|^\(.*\)/vetra/vdk/|\1/.dmp/.scripts/vdk/|')\" "$W/vetrac1.vtra"
"$W/stage3" "$W/vetrac1.vtra" --target=aarch64 -o "$W/s1"
"$W/s1" "$W/vetrac1.vtra" -o "$W/s2"
"$W/s2" "$W/vetrac1.vtra" -o "$W/s3"
cmp "$W/s2" "$W/s3" || { echo "FAIL: v0.0.1 Triple Test mismatch"; exit 1; }
"$W/s3" "$X/smoke1.vtra" -o "$W/smoke1_direct" --emit-vbf "$W/smoke1.vbf"
"$W/s3" --from-vbf "$W/smoke1.vbf" -o "$W/smoke1_from_vbf"
cmp "$W/smoke1_direct" "$W/smoke1_from_vbf" || { echo "FAIL: from-vbf mismatch"; exit 1; }
set +e; "$W/smoke1_direct"; RC=$?; set -e
[ "$RC" -eq 42 ] || { echo "FAIL: smoke1 got $RC"; exit 1; }
echo "PASS: Vetra v0.0.1 OpenBSD AArch64 Triple Test verified"
