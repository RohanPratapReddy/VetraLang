#!/bin/sh
# A recovery module (DCVBF) of major 3: for a few programs the manifest and the key-gated recovery must give the source back byte for byte, the plain
# projection (strip, no key needed) must be the plain module, a rewrapped module must still recover, and the machine code must be the one of the plain
# module. The keys are the public test vector of RFC 8032 (test 1); they protect nothing.
# usage: recovery.sh <compl> <pbc> <scratch>
CC=${1:?usage: recovery.sh <compl> <pbc> <scratch>}; PBC=${2:?}; S=${3:?}
ROOT=$(cd "$(dirname "$0")/../../../.." && pwd)
PUB=d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a
SEED=9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60
rm -rf "$S"; mkdir -p "$S"; ulimit -c 0
bad=0; n=0
for b in arith_basic cls_basic float_basic closure_capture struct_basic; do
  f=$ROOT/tests/vetrac/compl/lang/$b.vtra; n=$((n+1))
  "$CC" --seed-dialect --emit-dcvbf --recipient $PUB -o "$S/u.vbf" "$f" > "$S/u.log" 2>&1 || { echo "FAILED: $b: module: $(grep -v warning "$S/u.log" | tail -1)"; bad=$((bad+1)); continue; }
  "$PBC" --dcv-verify "$S/u.vbf" --seed $SEED --raw-key 2>&1 | grep -q "recovered: byte identical" || { echo "FAILED: $b: the module does not recover byte for byte"; bad=$((bad+1)); continue; }
  "$CC" --seed-dialect -o "$S/plain.vbf" "$f" > /dev/null 2>&1
  "$CC" --dcv-strip "$S/u.vbf" -o "$S/stripped.vbf" > "$S/strip.log" 2>&1 || { echo "FAILED: $b: strip: $(tail -1 "$S/strip.log")"; bad=$((bad+1)); continue; }
  cmp -s "$S/plain.vbf" "$S/stripped.vbf" || { echo "FAILED: $b: the stripped module is not the plain module"; bad=$((bad+1)); continue; }
  "$CC" --dcv-rewrap "$S/u.vbf" --seed $SEED -o "$S/rewrapped.vbf" > "$S/rewrap.log" 2>&1 || { echo "FAILED: $b: rewrap: $(tail -1 "$S/rewrap.log")"; bad=$((bad+1)); continue; }
  "$PBC" --dcv-verify "$S/rewrapped.vbf" --seed $SEED --raw-key 2>&1 | grep -q "recovered: byte identical" || { echo "FAILED: $b: the rewrapped module does not recover"; bad=$((bad+1)); continue; }
  "$PBC" --profile=release "$S/plain.vbf" -o "$S/p.bin" > /dev/null 2>&1; "$PBC" --profile=release "$S/u.vbf" -o "$S/u.bin" > /dev/null 2>&1
  cmp -s "$S/p.bin" "$S/u.bin" || { echo "FAILED: $b: the machine code of the recovery module differs from the plain one"; bad=$((bad+1)); continue; }
done
echo "recovery: $n programs, $bad failed"
[ $bad = 0 ]
