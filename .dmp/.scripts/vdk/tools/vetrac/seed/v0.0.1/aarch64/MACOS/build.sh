#!/bin/sh
# Native macOS arm64 (Apple Silicon) v0.0.1 bootstrap script (requires a stage-0 or cross-built v0.0.1 compiler as $1).
set -eu
if [ "$(uname -s)" != "Darwin" ] || [ "$(uname -m)" != "arm64" ]; then
    echo "Refusing to run macOS arm64 v0.0.1 bootstrap on $(uname -s)/$(uname -m)" >&2
    exit 1
fi
BOOT="${1:-}"
if [ -z "$BOOT" ] || [ ! -x "$BOOT" ]; then
    echo "Usage: $0 <path-to-bootstrap-compiler>" >&2
    exit 1
fi
DIR="$(cd "$(dirname "$0")" && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')"
X="$DIR/../../x86_64/LINUX"
T="${TMPDIR:-/tmp}"
W="$T/vetra_seed1_aarch64_macos_$$"
mkdir -p "$W"
trap 'rm -rf "$W"' EXIT
sh \"$(printf '%s' \"$DIR/assemble.sh\" | sed 's|^\(.*\)/vetra/vdk/|\1/.dmp/.scripts/vdk/|')\" "$W/vetrac1.vtra"
"$BOOT" "$W/vetrac1.vtra" -o "$W/s1"
"$W/s1" "$W/vetrac1.vtra" -o "$W/s2"
"$W/s2" "$W/vetrac1.vtra" -o "$W/s3"
cmp "$W/s2" "$W/s3" || { echo "FAIL: v0.0.1 Triple Test mismatch"; exit 1; }
"$W/s3" "$X/smoke1.vtra" -o "$W/smoke1_direct" --emit-vbf "$W/smoke1.vbf"
"$W/s3" --from-vbf "$W/smoke1.vbf" -o "$W/smoke1_from_vbf"
cmp "$W/smoke1_direct" "$W/smoke1_from_vbf" || { echo "FAIL: from-vbf mismatch"; exit 1; }
set +e; "$W/smoke1_direct"; RC=$?; set -e
[ "$RC" -eq 42 ] || { echo "FAIL: smoke1 got $RC"; exit 1; }
echo "PASS: Vetra v0.0.1 macOS arm64 Triple Test verified"
