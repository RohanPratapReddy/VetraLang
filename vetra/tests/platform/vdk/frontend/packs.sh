#!/bin/sh
# packs.sh PACK_FILE_BINARY CONVERT_BINARY : checks of the compile-time packs (docs/conventions/struct,classes-and-functions.md section 30.7): instance names, unrolled bodies, units without a pack, the assignment spelling `=`, untyped declarations.
PF=$1; CF=$2
HERE=$(cd "$(dirname "$0")" && pwd)
bad=0
check() { if [ "$2" = "$3" ]; then echo "ok $1"; else echo "fail $1: got '$2' want '$3'"; bad=$((bad+1)); fi; }
CASE=$HERE/convert_cases
out=$("$PF" < "$CASE/pack_rules.vtra")
for n in superposition_rule__c_b_b_c_sin_like_cos_like_c_b_b_c_a_a_ multivariate_product_rule__d_sin_like_cos_like_affine_d_b_b_b_d_a_a_b_slope_ chain_rule__d_sin_like_cos_like_sin_like_d_b_a_a_d_a_a_a_; do
    check "instance $n" "$(printf '%s\n' "$out" | grep -c "^\$fn:\"$n\"")" 1
done
check "lockstep loop is unrolled (two blocks of the first superposition, one of the keyword case)" "$(printf '%s\n' "$out" | grep -c 'out <- out + const_')" 3
check "template definitions are removed" "$(printf '%s\n' "$out" | grep -c '\$fn: *"superposition_rule"(\$var \*const')" 0
check "keyword entry fills the second parameter" "$(printf '%s\n' "$out" | grep -c 'affine(args_2_0, kwargs_2_slope)')" 1
check "pop shortens the pack (chain of three: two loop blocks)" "$(printf '%s\n' "$out" | awk '/^\$fn:"chain_rule__d_/ {f=1} f && /out <- (cos_like|sin_like)\(out/ {n++} END {print n+0}')" 2
check "a unit without a pack is unchanged" "$(printf '$fn:"f"(int64 a) -> int64 { $ret a * 2; }\n' | "$PF")" same
check "pack syntax of an unused template alone is removed and converts" "$("$CF" < "$CASE/pack_rules.vtra" | head -n 1 | cut -d' ' -f1)" ok
# the assignment spelling `=` and untyped declarations
check "= is an assignment and a declaration" "$(printf '$fn:"g"($var x) -> float64 { $var out = 1; out = out * x; out += 1; $ret out; }\n' | "$CF" | head -n 1 | cut -d' ' -f1)" ok
check "= in a loop body is a loop carried assignment" "$(printf '$fn:"g"($var x) -> float64 { $var: float64 out = 1.0; $var: int64 k = 0; $while (k < 3) { out = out * x; k = k + 1; } $ret out; }\n' | "$CF" | head -n 1 | cut -d' ' -f1)" ok
check "untyped var with an integer immediate is float64" "$(printf '$fn:"g"($var x) -> float64 { $var out <- 0; out <- out + 2.5 * x; $ret out; }\n' | "$CF" | head -n 1 | cut -d' ' -f1)" ok
check "enum member values keep their = outside function bodies" "$(printf '$enum Color { Red = 1, Green = 2 }\n$fn:"f"() -> int64 { $ret 1; }\n' | "$CF" | head -n 1 | cut -d' ' -f1)" ok
[ $bad -eq 0 ]
