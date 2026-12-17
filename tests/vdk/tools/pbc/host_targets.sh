#!/bin/sh
# pbc must produce an image for every target that has a back end, for a program that only returns. Windows and OpenBSD x86-64 crashed here (state slots overlapped the trap stubs).
# Usage: host_targets.sh <compl> <pbc>
COMPL=${1:?compl}; PBC=${2:?pbc}
ROOT=$(cd "$(dirname "$0")/../../../.." && pwd); . "$ROOT/tests/progress.sh" 2>/dev/null
W=$(mktemp -d "${TMPDIR:-/root/.tmp}/hosttargets.XXXXXX"); trap 'rm -rf "${W:?}"' EXIT
printf '$lang: 6;\n$fn: main(int64 argc, ptr argv) -> int64 { $ret 3; }\n' > "$W/p.vtra"
pass=0; fail=0
for t in x86_64-linux aarch64-linux riscv64-linux x86_64-windows aarch64-windows aarch64-macos x86_64-macos x86_64-freebsd aarch64-freebsd x86_64-openbsd aarch64-openbsd x86_64-netbsd aarch64-android; do
  "$COMPL" --target=$t --emit-vbf "$W/p.vbf" -o "$W/p.vbf" "$W/p.vtra" > "$W/log" 2>&1
  "$PBC" --target=$t "$W/p.vbf" -o "$W/p.$t" >> "$W/log" 2>&1; rc=$?
  if [ "$rc" = 0 ] && [ -s "$W/p.$t" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL $t (exit $rc)"; fi
done
echo "host targets: passed $pass, failed $fail"
[ "$fail" = 0 ]
