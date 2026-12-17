#!/bin/sh
set -eu
if [ "$(uname -s)" != "FreeBSD" ]; then
    echo "Refusing to run FreeBSD AArch64 seed bootstrap on $(uname -s)/$(uname -m)" >&2
    exit 1
fi
case $(uname -m) in
    aarch64 | arm64 | evbarm) ;;
    *) echo "Refusing to run FreeBSD AArch64 seed bootstrap on $(uname -s)/$(uname -m)" >&2; exit 1 ;;
esac
DIR="$(cd "$(dirname "$0")" && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')"
ONE="$DIR/../../x86_64/LINUX"
T="${TMPDIR:-/tmp}"
mkdir -p "$T"
cd "$DIR"
sh \"$(printf '%s' \"$DIR/assemble.sh\" | sed 's|^\(.*\)/vetra/vdk/|\1/.dmp/.scripts/vdk/|')\" "$DIR/stage1.vtra"
cleanup() { rm -f seed.o seed stage1 stage2 stage3 smoke0 smoke3 bc_b bc_r bc_x.bc bad.vtra bad; }
trap cleanup EXIT
cc -c seed.s -o seed.o 2>/dev/null || as seed.s -o seed.o
ld seed.o -o seed
./seed "$ONE/smoke.vtra" -o smoke0
set +e; ./smoke0; RC0=$?; set -e
[ "$RC0" -eq 42 ] || { echo "FAIL: smoke0 got $RC0"; exit 1; }
./seed stage1.vtra -o stage1
./stage1 stage1.vtra --target=aarch64 -o stage2
./stage2 stage1.vtra --target=aarch64 -o stage3
cmp stage2 stage3 || { echo "FAIL: Triple Test mismatch"; exit 1; }
./stage3 "$ONE/smoke.vtra" --target=aarch64 -o smoke3
set +e; ./smoke3; RC3=$?; set -e
[ "$RC3" -eq 42 ] || { echo "FAIL: smoke3 got $RC3"; exit 1; }
./stage3 stage1.vtra --target=aarch64 -o bc_b --emit-bc bc_x.bc
./stage3 --from-bc bc_x.bc --target=aarch64 -o bc_r
cmp bc_b bc_r && cmp bc_b stage3 || { echo "FAIL: bytecode mismatch"; exit 1; }
printf '$fn: bad() -> int64 { $async; $ret 0; }\n' > bad.vtra
if ./stage3 bad.vtra --target=aarch64 -o bad; then echo "FAIL: expected refusal"; exit 1; fi
echo "PASS: Vetra v0.0.0 FreeBSD AArch64 Triple Test verified"
