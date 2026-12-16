#!/bin/sh
# var compress then decompress gives the same bytes back for inputs of different kinds; damaged packed files are refused.
# Usage: compress_round_trip.sh <var>
set -u
ulimit -c 0
VAR=${1:?var}
ROOT=$(cd "$(dirname "$0")/../../../.." && pwd)
W=$(mktemp -d "${TMPDIR:-/root/.tmp}/varround.XXXXXXXXXX") || exit 2
trap 'rm -rf "$W"' EXIT
fail=0
: > "$W/empty"
printf 'a' > "$W/one"
head -c 1000000 /dev/zero > "$W/zeros"
yes 'the same line again and again' | head -c 500000 > "$W/repeat"
head -c 300000 /dev/urandom > "$W/random"
find "$ROOT/vetra/vdk/tools/vcmd" -name '*.vtra' | sort | xargs cat > "$W/source"
head -c 2000000 "$VAR" > "$W/machine"
cat "$ROOT"/vetra/vdk/tools/vetrac/pbc/compile/machine/x86_64/linux.vtra > "$W/one_source_file"
[ -n "${SAMPLE_VBF:-}" ] && cp "$SAMPLE_VBF" "$W/container"
for f in "$W"/*; do
  n=$(basename "$f")
  size=$(wc -c < "$f")
  if ! timeout 300 "$VAR" compress "$f" "$W/$n.packed" >"$W/log" 2>&1; then echo "FAIL $n compress $(head -c 200 "$W/log")"; fail=1; continue; fi
  packed=$(wc -c < "$W/$n.packed")
  if ! timeout 300 "$VAR" decompress "$W/$n.packed" "$W/$n.back" >"$W/log" 2>&1; then echo "FAIL $n decompress $(head -c 200 "$W/log")"; fail=1; continue; fi
  if cmp -s "$f" "$W/$n.back"; then echo "ok $n $size -> $packed (xz: $(xz -9 -c "$f" | wc -c))"; else echo "FAIL $n differs"; fail=1; fi
done
# one changed byte or a shortened file has to be refused
for kind in flipped short; do
  cp "$W/source.packed" "$W/$kind"
  s=$(wc -c < "$W/$kind")
  if [ $kind = flipped ]; then printf '\125' | dd of="$W/$kind" bs=1 seek=$((s / 2)) conv=notrunc status=none; else truncate -s $((s - 7)) "$W/$kind"; fi
  timeout 300 "$VAR" decompress "$W/$kind" "$W/$kind.back" >/dev/null 2>&1; rc=$?
  if [ $rc -ne 0 ] && [ $rc -lt 124 ]; then echo "ok $kind refused ($rc)"; else echo "FAIL $kind rc=$rc"; fail=1; fi
done
exit $fail
