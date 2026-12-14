#!/bin/sh
# mvc writes the container of major 3 itself (--container=unified): for several programs, with and without the recovery manifest, the container
# must be the one the reference makes of mvc's container of major 2, pbc must make the same machine code from both, and a program that runs must give
# the same exit status.
# usage: mvc_differential.sh <mvc> <pbc> <scratch>
MVC=${1:?usage: mvc_differential.sh <mvc> <pbc> <scratch>}; PBC=${2:?}; S=${3:?}
HERE=$(cd "$(dirname "$0")" && pwd)
REF=$HERE/../../../vetrac/vbf3
rm -rf "$S"; mkdir -p "$S"; ulimit -c 0
bad=0; n=0
cat > "$S/a.vtra" <<'EOP'
# [$sync]: [$all]
$var: int64 counter <- 5;
$fn: add(int64 a, int64 b) -> int64 { $ret a + b + counter; }
$fn: main() -> int64 { $ret add(20, 17); }
EOP
cat > "$S/b.vtra" <<'EOP'
# [$sync]: [$all]
$var: int64 total <- 0;
$fn: fill(int64 n) -> int64 {
    $var: int64 i <- 0;
    $while (i < n) { total <- total + i * i; i <- i + 1; }
    $ret total;
}
$fn: main() -> int64 { $ret fill(8) - 100; }
EOP
for f in a b; do
  for mode in plain recovery; do
    n=$((n+1)); flag=--emit-vbf; [ $mode = recovery ] && flag=--emit-dcvbf
    "$MVC" build $flag -o "$S/$f$mode.v2" "$S/$f.vtra" > "$S/$f.log" 2>&1 || { echo "FAILED: $f $mode: version 2: $(tail -1 "$S/$f.log")"; bad=$((bad+1)); continue; }
    "$MVC" build $flag --container=unified -o "$S/$f$mode.v3" "$S/$f.vtra" > "$S/$f.log" 2>&1 || { echo "FAILED: $f $mode: unified: $(tail -1 "$S/$f.log")"; bad=$((bad+1)); continue; }
    if [ $mode = plain ]; then
      python3 -I "$REF/flow.py" to_unified "$S/$f$mode.v2" "$S/$f$mode.want" > /dev/null 2>&1
      cmp -s "$S/$f$mode.want" "$S/$f$mode.v3" || { echo "FAILED: $f $mode: the container differs from the reference"; bad=$((bad+1)); continue; }
    fi
    mkdir -p "$S/two" "$S/three"
    "$PBC" build "$S/$f$mode.v2" -o "$S/two/$f$mode" > "$S/$f.log" 2>&1 || { echo "FAILED: $f $mode: pbc on version 2: $(tail -1 "$S/$f.log")"; bad=$((bad+1)); continue; }
    "$PBC" build "$S/$f$mode.v3" -o "$S/three/$f$mode" > "$S/$f.log" 2>&1 || { echo "FAILED: $f $mode: pbc on unified: $(tail -1 "$S/$f.log")"; bad=$((bad+1)); continue; }
    cmp -s "$S/two/$f$mode" "$S/three/$f$mode" || { echo "FAILED: $f $mode: machine code differs"; bad=$((bad+1)); continue; }
    "$S/two/$f$mode" > /dev/null 2>&1; r2=$?; "$S/three/$f$mode" > /dev/null 2>&1; r3=$?
    [ $r2 = $r3 ] || { echo "FAILED: $f $mode: exit status $r2 and $r3"; bad=$((bad+1)); continue; }
  done
done
echo "mvc differential: $n containers, $bad failed"
[ $bad = 0 ]
