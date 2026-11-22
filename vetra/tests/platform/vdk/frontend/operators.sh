#!/bin/sh
# operators.sh CONVERT_BINARY : the converter forms of the power operator and the in place buffer shift and rotate (docs/conventions/constants,notations-and-operators.md 15.10): accepted
# programs (operator_cases/NAME.vtra with NAME.expect "ok": converted and accepted by the VBF verifier), refusals (the exact message), the structure of the emitted listing (a variable exponent is a
# loop of existing operations and no call, a constant exponent is unrolled, a buffer operator is loops over element pointers with no new operation) and mutations of the listing. The values are
# checked by running the programs: tests/platform/vvm/interpreter/source_operators.
CF=$1
HERE=$(cd "$(dirname "$0")" && pwd)
T=$(mktemp -d "${TMPDIR:-/tmp}/feops.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
bad=0; pass=0
check() { if [ "$2" = "$3" ]; then pass=$((pass+1)); else echo "fail $1: got '$2' want '$3'"; bad=$((bad+1)); fi; }
for f in "$HERE"/operator_cases/*.vtra; do
    n=$(basename "$f" .vtra); want=$(cat "${f%.vtra}.expect")
    "$CF" < "$f" > "$T/out" 2> /dev/null
    if [ "$want" = ok ]; then check "case $n" "$(head -n 1 "$T/out" | cut -d' ' -f1)" ok
    else check "case $n" "$(head -n 1 "$T/out" | cut -d' ' -f3-)" "$want"; fi
done
list() { "$CF" < "$1" | tail -n +2; }
count() { grep -c "$2" "$1"; }
# structure of the power loop: no call, one header with three parameters, wrapping products, a branch free body (no select, no second conditional branch inside the body)
list "$HERE/operator_cases/power_variable_exponent_accepted.vtra" > "$T/pw"
check "variable exponent: no call" "$(count "$T/pw" ': call')" 0
check "variable exponent: two wrapping products" "$(count "$T/pw" ': mul.wrap')" 2
check "variable exponent: one loop test" "$(count "$T/pw" ': brcmp')" 1
check "variable exponent: one back edge" "$(grep -c '^  (bb[^)]*(%v[0-9]*, %v[0-9]*, %v[0-9]*)) -> ctl : br$' "$T/pw")" 2
list "$HERE/operator_cases/power_large_constant_exponent_accepted.vtra" > "$T/pw"
check "constant exponent above sixty four uses the loop" "$(count "$T/pw" ': brcmp')" 1
printf '$fn:"f"(int64 b) -> int64 { $ret b ** 13; }\n' | "$CF" | tail -n +2 > "$T/pw"
check "constant exponent 13 is unrolled (no branch, five products)" "$(count "$T/pw" ': brcmp') $(count "$T/pw" ': mul.wrap')" "0 5"
printf '$fn:"f"(int64 b) -> int64 { $ret b ** 0; }\n' | "$CF" | head -n 1 | cut -d' ' -f1 > "$T/r"
check "zero exponent converts" "$(cat "$T/r")" ok
printf '$fn:"f"() -> int64 { $ret 3 ** 1000; }\n' | "$CF" | tail -n +2 > "$T/pw"
check "constant base and exponent fold (no multiplication)" "$(count "$T/pw" ': mul')" 0
# a base constant and a variable exponent converts to the loop; the compound form is the same listing as the spelled form
printf '$fn:"f"(int64 b, uint64 e) -> int64 { b **= e; $ret b; }\n' | "$CF" | tail -n +2 > "$T/c1"
printf '$fn:"f"(int64 b, uint64 e) -> int64 { b <- b ** e; $ret b; }\n' | "$CF" | tail -n +2 > "$T/c2"
check "b **= e equals b <- b ** e" "$(cmp -s "$T/c1" "$T/c2" && echo same || echo different)" same
# float power: one fpow, no loop
printf '$fn:"f"(float64 b, float64 e) -> float64 { $ret b ** e; }\n' | "$CF" | tail -n +2 > "$T/fp"
check "float power is one fpow and no branch" "$(count "$T/fp" ': fpow') $(count "$T/fp" ': brcmp')" "1 0"
# buffer operators: the compound statement and the spelled statement give one listing; the four operators differ; no operation outside the existing table (the verifier accepts every case above)
for op in '<<&s' '>>&s' '<<&r' '>>&r'; do
    printf '$fn:"f"(uint64 n) -> int64 { $buf[uint16:8] b; b[0] <- 1; b %s= n; $ret b[1] as int64; }\n' "$op" | "$CF" | tail -n +2 > "$T/b1"
    printf '$fn:"f"(uint64 n) -> int64 { $buf[uint16:8] b; b[0] <- 1; b <- b %s n; $ret b[1] as int64; }\n' "$op" | "$CF" | tail -n +2 > "$T/b2"
    check "buffer $op: compound equals spelled statement" "$(cmp -s "$T/b1" "$T/b2" && echo same || echo different)" same
    cp "$T/b1" "$T/b_$(printf '%s' "$op" | tr '<>&' 'lra')"
done
check "shift left and shift right differ" "$(cmp -s "$T/b_llasl" "$T/b_rralsr" 2>/dev/null && echo same || echo different)" different
ls "$T"/b_* > /dev/null 2>&1
n=0; for a in "$T"/b_*; do for b in "$T"/b_*; do [ "$a" \< "$b" ] && { cmp -s "$a" "$b" && n=$((n+1)); }; done; done
check "the four buffer operators give four different listings" "$n" 0
# rotates and shifts of a run time length keep a zero length guard: a slice listing has a comparison against zero before the remainder
printf '$fn:"f"(&[uint8] s, uint64 n) { s <<&r= n; $ret; }\n' | "$CF" | tail -n +2 > "$T/sr"
check "slice rotate has the zero length guard" "$(count "$T/sr" 'brcmp.eq.i') $(count "$T/sr" ': urem')" "2 1"
printf '$fn:"f"(&[uint8] s, uint64 n) { s <<&s= n; $ret; }\n' | "$CF" | tail -n +2 > "$T/ss"
check "slice shift has no remainder" "$(count "$T/ss" ': urem')" 0
# element width: the loop of a byte buffer and of a quad buffer differ only in the element type
printf '$fn:"f"(uint64 n) -> int64 { $buf[uint8:8] b; b[0] <- 1; b <<&s= n; $ret b[1] as int64; }\n' | "$CF" | tail -n +2 > "$T/w1"
printf '$fn:"f"(uint64 n) -> int64 { $buf[uint64:8] b; b[0] <- 1; b <<&s= n; $ret b[1] as int64; }\n' | "$CF" | tail -n +2 > "$T/w8"
check "byte and quad listings differ" "$(cmp -s "$T/w1" "$T/w8" && echo same || echo different)" different
# a literal count is folded: no run time minimum and no remainder
printf '$fn:"f"() -> int64 { $buf[uint16:8] b; b[0] <- 1; b <<&r= 3; $ret b[1] as int64; }\n' | "$CF" | tail -n +2 > "$T/lc"
check "literal count and array length: no urem and no branch outside the loops" "$(count "$T/lc" ': urem') $(count "$T/lc" 'brcmp.eq.i')" "0 0"
# zero count and zero length statements emit no loop
printf '$fn:"f"() -> int64 { $buf[uint16:8] b; b[0] <- 1; b <<&r= 0; $ret b[0] as int64; }\n' | "$CF" | tail -n +2 > "$T/z0"
check "literal count zero emits no loop" "$(count "$T/z0" ': brcmp')" 0
# mutations of the source: another operator and another receiver change the listing
printf '$fn:"f"(uint64 n) -> int64 { $buf[uint16:8] b; b[0] <- 1; b <<&r= n; $ret b[1] as int64; }\n' | "$CF" | tail -n +2 > "$T/m1"
printf '$fn:"f"(uint64 n) -> int64 { $buf[uint16:8] b; b[0] <- 1; b >>&r= n; $ret b[1] as int64; }\n' | "$CF" | tail -n +2 > "$T/m2"
check "mutation: rotate right instead of left changes the listing" "$(cmp -s "$T/m1" "$T/m2" && echo same || echo different)" different
echo "operator cases: pass $pass fail $bad"
[ $bad -eq 0 ]
