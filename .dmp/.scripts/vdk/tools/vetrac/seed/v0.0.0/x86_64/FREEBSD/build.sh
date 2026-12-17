#!/bin/sh
set -eu
if [ "$(uname -s)" != "FreeBSD" ] || [ "$(uname -m)" != "amd64" -a "$(uname -m)" != "x86_64" ]; then
    echo "Refusing to run FreeBSD x86_64 seed bootstrap on $(uname -s)/$(uname -m)" >&2
    exit 1
fi
DIR="$(cd "$(dirname "$0")" && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')"
T="${TMPDIR:-/tmp}"
mkdir -p "$T"
cd "$DIR"
sh \"$(printf '%s' \"$DIR/assemble.sh\" | sed 's|^\(.*\)/vetra/vdk/|\1/.dmp/.scripts/vdk/|')\" "$DIR/stage1.vtra"
cleanup() { rm -f seed.o seed stage1 stage2 stage3 smoke0 smoke3 bc_d bc_b bc_r bc_x.bc; }
trap cleanup EXIT
as --64 seed.s -o seed.o
ld seed.o -o seed
./seed ../LINUX/smoke.vtra -o smoke0
set +e; ./smoke0; RC0=$?; set -e
[ "$RC0" -eq 42 ] || { echo "FAIL: smoke0 got $RC0"; exit 1; }
./seed stage1.vtra -o stage1
./stage1 stage1.vtra -o stage2
./stage2 stage1.vtra -o stage3
cmp stage2 stage3 || { echo "FAIL: Triple Test mismatch"; exit 1; }
./stage3 ../LINUX/smoke.vtra -o smoke3
set +e; ./smoke3; RC3=$?; set -e
[ "$RC3" -eq 42 ] || { echo "FAIL: smoke3 got $RC3"; exit 1; }
./stage3 stage1.vtra --direct -o bc_d
./stage3 stage1.vtra -o bc_b --emit-bc bc_x.bc
./stage3 --from-bc bc_x.bc -o bc_r
cmp bc_d bc_b && cmp bc_b bc_r && cmp bc_b stage3 || { echo "FAIL: bytecode mismatch"; exit 1; }
echo "PASS: Vetra v0.0.0 FreeBSD x86_64 Triple Test verified"
