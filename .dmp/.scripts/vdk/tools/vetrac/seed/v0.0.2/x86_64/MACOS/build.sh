#!/bin/sh
# Native macOS x86_64 v0.0.2 bootstrap script (requires a v0.0.1 compiler as $1).
set -eu
if [ "$(uname -s)" != "Darwin" ] || [ "$(uname -m)" != "x86_64" ]; then
    echo "Refusing to run macOS x86_64 v0.0.2 bootstrap on $(uname -s)/$(uname -m)" >&2
    exit 1
fi
V1="${1:-}"
if [ -z "$V1" ] || [ ! -x "$V1" ]; then
    echo "Usage: $0 <path-to-vetrac-v0.0.1>" >&2
    exit 1
fi
DIR="$(cd "$(dirname "$0")" && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')"
T="${TMPDIR:-/tmp}"
W="$T/vetra_seed2_x86_64_macos_$$"
mkdir -p "$W"
trap 'rm -rf "$W"' EXIT
sh \"$(printf '%s' \"$DIR/assemble.sh\" | sed 's|^\(.*\)/vetra/vdk/|\1/.dmp/.scripts/vdk/|')\" "$DIR/vetrac2.vtra"
"$V1" "$DIR/vetrac2.vtra" -o "$W/s1"
"$W/s1" "$DIR/vetrac2.vtra" -o "$W/s2"
"$W/s2" "$DIR/vetrac2.vtra" -o "$W/s3"
cmp "$W/s2" "$W/s3" || { echo "FAIL: v0.0.2 Triple Test mismatch"; exit 1; }
"$W/s3" "$DIR/../LINUX/smoke2.vtra" -o "$W/smoke2_direct"
"$W/s3" "$DIR/../LINUX/smoke2.vtra" --emit-vbf "$W/smoke2.vbf"
"$W/s3" --from-vbf "$W/smoke2.vbf" -o "$W/smoke2_from_vbf"
"$W/s3" "$DIR/../LINUX/smoke2.vtra" --emit-dcvbf "$W/smoke2.dcvbf"
"$W/s3" --from-vbf "$W/smoke2.dcvbf" -o "$W/smoke2_from_dcvbf"
cmp "$W/smoke2_direct" "$W/smoke2_from_vbf" && cmp "$W/smoke2_direct" "$W/smoke2_from_dcvbf" || { echo "FAIL: VBF/DCVBF round-trip mismatch"; exit 1; }
set +e; "$W/smoke2_direct"; RC=$?; set -e
[ "$RC" -eq 42 ] || { echo "FAIL: smoke2 got $RC"; exit 1; }
echo "PASS: Vetra v0.0.2 macOS x86_64 Triple Test verified"
