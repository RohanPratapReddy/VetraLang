#!/bin/sh
# Builds vbf_exec, the runner of containers with machine code: build_exec.sh <output> <compl> <pbc_core>
# The unit is that of pbc (its own main renamed) followed by vvm/exec/native/main.vtra and a digest of the unit, part of the cache key.
set -eu
SCRIPTS=$(cd "$(dirname "$0")" && pwd)
HERE=$(printf '%s\n' "$SCRIPTS" | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')
TOOLS=$HERE/../../tools/vetrac
OUT=${1:?usage: build_exec.sh <output> <compl> <pbc_core>}
CC=${2:?compl}
CORE=${3:?pbc_core}
B=${TMPDIR:-/root/.tmp}
W=$(mktemp -d "$B/exec_build.XXXXXXXXXX")
trap 'rm -rf "$W"' EXIT
PBC_UNIT="$W/pbc.vtra" sh "$SCRIPTS/../../tools/vetrac/pbc/build_pbc.sh" "$W/pbc" "$CC" "$CORE"
sed 's/^\$fn: main(/$fn: pbc_command_main(/' "$W/pbc.vtra" > "$W/unit.vtra"
sed '/^\$lang:/d' "$HERE/exec/native/main.vtra" >> "$W/unit.vtra"
ID=$(sha256sum "$W/unit.vtra" | cut -c1-64)
printf '\n$fn: nx_build_id() -> ptr { $ret "%s"; }\n' "$ID" >> "$W/unit.vtra"
COMPL="$CC" PBC="$CORE" sh "$TOOLS/compile_native.sh" --seed-dialect --profile=release "$W/unit.vtra" -o "$OUT"
