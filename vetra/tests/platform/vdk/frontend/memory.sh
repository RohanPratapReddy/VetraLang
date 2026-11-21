#!/bin/sh
# memory.sh CONVERT_BINARY VETRA_DIR : type space cases: handwritten programs (memory_cases/*.vtra, expect "ok": converted and accepted by the VBF verifier),
# oracle programs of the compiler ladder (memory_oracle.list: converted and verified, with the natively checked return code present), negative cases
# (memory_cases/negative: exact diagnostic) and source corruptions (each mutated program must be refused).
CF=$1; VETRA=$2
HERE=$(cd "$(dirname "$0")" && pwd)
LAD=$VETRA/tests/platform/vdk/compiler/ladder/levels/cases
T=$(mktemp -d "${TMPDIR:-/tmp}/femem.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
bad=0; pass=0
check() { if [ "$2" = "$3" ]; then pass=$((pass+1)); else echo "fail $1: got '$2' want '$3'"; bad=$((bad+1)); fi; }
for f in "$HERE"/memory_cases/*.vtra; do
    n=$(basename "$f" .vtra)
    check "case $n" "$("$CF" < "$f" | head -n 1 | cut -d' ' -f1)" "$(cat "${f%.vtra}.expect")"
done
for f in "$HERE"/memory_cases/negative/*.vtra; do
    n=$(basename "$f" .vtra)
    check "negative $n" "$("$CF" < "$f" | head -n 1 | cut -d' ' -f3-)" "$(cat "${f%.vtra}.expect")"
done
# oracle programs: converted and verified; the oracle return code file must exist
while read -r rel; do
    [ -n "$rel" ] || continue
    src=$LAD/$rel
    check "oracle $rel converts" "$("$CF" < "$src" | head -n 1 | cut -d' ' -f1)" ok
    check "oracle $rel has a return code" "$([ -f "${src%.vtra}.rc" ] && echo yes || echo no)" yes
done < "$HERE/memory_oracle.list"
# corruptions: a wrong store type, a missing field, an out of range index width, a truncated declaration must each be refused
mut() { sed "$2" "$HERE/memory_cases/$1.vtra" | "$CF" | head -n 1 | cut -d' ' -f1; }
check "corrupt field name" "$(mut struct_fields 's/s\.z <- 1/s.w <- 1/')" err
check "corrupt pointer type" "$(mut pointer_roundtrip 's/&int64 p/\&int64 p <- 0 - 1; \$var: int32 zz/')" err
check "corrupt array type" "$(mut array_index_store 's/Arr\[int32:4\]/Arr[int32:q]/')" err
check "corrupt slice bound" "$(mut slice_of_slice 's/a\[2:7\]/a[2:/')" err
check "corrupt struct type" "$(mut struct_fields 's/\$struct:P {/$struct:P { P self;/')" err
check "corrupt deref" "$(mut pointer_roundtrip 's/\*p <- \*p + 3/*x <- 3/')" err
echo "memory cases: pass $pass fail $bad"
[ $bad -eq 0 ]
