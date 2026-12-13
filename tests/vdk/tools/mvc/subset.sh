#!/bin/sh
# The programs of compl's test layer that fall inside mvc: each is built with mvc (strict, then the relaxed dialect) and with compl, both are
# run, and status and output are compared. Usage: sh subset.sh <mvc> <compl> [scratch]
set -u
ROOT=$(cd "$(dirname "$0")/../../../.." && pwd)
MVC=$1
COMPL=$2
# compl writes the container and pbc, which stands beside it, makes the program: the wrapper does both steps
export COMPL=$COMPL
NATIVE=$(cd "$(dirname "$0")" && pwd)/../../../../vetra/vdk/tools/vetrac/compile_native.sh
W=${3:-${TMPDIR:?set TMPDIR or name a scratch folder}/mvc_subset_$$}
mkdir -p "$W"
total=0 built=0 same=0 differ=0 relaxed=0
for src in "$ROOT"/tests/vetrac/compl/lang/*.vtra "$ROOT"/tests/vetrac/compl/multi/*/main.vtra; do
    [ -f "$src" ] || continue
    case $src in
        */main.vtra) name=multi_$(basename "$(dirname "$src")"); base=$(dirname "$src") ;;
        *) name=$(basename "$src" .vtra); base=${src%.vtra} ;;
    esac
    # programs that are meant to be refused are not run here
    if [ -f "$base.err" ] || [ -f "$base/err" ]; then continue; fi
    total=$((total + 1))
    mode=strict
    release=
    if [ -f "$base.prof" ] && grep -q release "$base.prof"; then release='--build=production --checks=off'; fi
    rm -f "$W/m" "$W/c"
    # mvc writes the container, vtra_lower (LOWER, default $VETRA_ROOT/bin/vtra_lower) makes the program
    LOWER=${LOWER:-${VETRA_ROOT:-.}/bin/vtra_lower}
    if ! { timeout 30 "$MVC" build $release "$src" -o "$W/m.vbf" && timeout 60 "$LOWER" build "$W/m.vbf" -o "$W/m"; } >"$W/$name.mvc" 2>&1 </dev/null; then
        mode=relaxed
        if ! { timeout 30 "$MVC" build --build=production --seed-dialect $release "$src" -o "$W/m.vbf" && timeout 60 "$LOWER" build "$W/m.vbf" -o "$W/m"; } >"$W/$name.mvc2" 2>&1 </dev/null; then
            rc=$?
            if grep -q 'error\[' "$W/$name.mvc2" || grep -q '^mvc:' "$W/$name.mvc2"; then :; else echo "FAIL $name: mvc stopped without a diagnostic"; head -3 "$W/$name.mvc2"; differ=$((differ + 1)); fi
            continue
        fi
    fi
    prof=""
    [ -f "$base.prof" ] && prof=$(cat "$base.prof")
    if [ "$mode" = relaxed ]; then prof="$prof --seed-dialect"; fi
    if ! timeout 60 sh "$NATIVE" $prof "$src" -o "$W/c" >"$W/$name.compl" 2>&1 </dev/null; then continue; fi
    built=$((built + 1))
    [ "$mode" = relaxed ] && relaxed=$((relaxed + 1))
    (cd "$W" && timeout 10 ./m </dev/null >m.out 2>m.err); got=$?
    (cd "$W" && timeout 10 ./c </dev/null >c.out 2>c.err); want=$?
    # a trap ends an mvc program with 101 and a compl program with 132 and the kind of the trap
    if [ "$got" = 101 ] && [ "$want" -ge 128 ]; then same=$((same + 1)); continue; fi
    if [ "$got" = "$want" ] && cmp -s "$W/m.out" "$W/c.out"; then same=$((same + 1)); else
        differ=$((differ + 1)); echo "FAIL $name ($mode): mvc $got, compl $want"; head -3 "$W/m.err"
    fi
done
echo "subset: $total runnable programs, $built built by both ($relaxed in the relaxed dialect), $same agree, $differ differ"
[ "$differ" = 0 ]
