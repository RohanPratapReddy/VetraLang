#!/bin/sh
# mvc writes the container of major 3: for several programs, with and without the recovery manifest, the container has major 3, the reference
# (tests/vetrac/vbf3) accepts it, pbc makes the same machine code from the plain and the recovery module, and the program gives the expected exit status.
# usage: mvc.sh <mvc> <pbc> <scratch>
MVC=${1:?usage: mvc.sh <mvc> <pbc> <scratch>}; PBC=${2:?}; S=${3:?}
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
want_a=42; want_b=40
for f in a b; do
  eval want=\$want_$f
  for mode in plain recovery; do
    n=$((n+1)); flag=--emit-vbf; [ $mode = recovery ] && flag=--emit-dcvbf
    "$MVC" build $flag -o "$S/$f$mode.vbf" "$S/$f.vtra" > "$S/$f.log" 2>&1 || { echo "FAILED: $f $mode: $(tail -1 "$S/$f.log")"; bad=$((bad+1)); continue; }
    [ "$(od -An -tu1 -j8 -N2 "$S/$f$mode.vbf" | tr -d ' ')" = "30" ] || { echo "FAILED: $f $mode: the container is not of major 3"; bad=$((bad+1)); continue; }
    python3 -I "$REF/reference.py" check "$S/$f$mode.vbf" > "$S/$f.log" 2>&1 || { echo "FAILED: $f $mode: the reference refuses the container: $(tail -1 "$S/$f.log")"; bad=$((bad+1)); continue; }
    mkdir -p "$S/$mode"
    "$PBC" build "$S/$f$mode.vbf" -o "$S/$mode/$f" > "$S/$f.log" 2>&1 || { echo "FAILED: $f $mode: pbc: $(tail -1 "$S/$f.log")"; bad=$((bad+1)); continue; }
    "$S/$mode/$f" > /dev/null 2>&1; r=$?
    [ $r = $want ] || { echo "FAILED: $f $mode: exit status $r, wanted $want"; bad=$((bad+1)); continue; }
  done
  cmp -s "$S/plain/$f" "$S/recovery/$f" || { echo "FAILED: $f: the machine code of the recovery module differs"; bad=$((bad+1)); }
done
echo "mvc: $n containers, $bad failed"
[ $bad = 0 ]
