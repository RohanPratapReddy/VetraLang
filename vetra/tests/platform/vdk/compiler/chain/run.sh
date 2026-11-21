#!/bin/sh
# tests/platform/vdk/compiler/chain/run.sh : the bootstrap chain (platform/vdk/compiler/build_chain.sh) and the self-hosting fixed point. Format: docs/.vetra/tests/platform/vdk/compiler/chain/FORMAT.md.
# Usage: sh run.sh      Environment: TMPDIR. POSIX sh + coreutils + awk + setarch only; nothing is read from the primitive layers' build
# state (the chain script builds its own primitive compiler). One line FAIL chain/<name>: <detail> per failure and a last line with the counts.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
ROOT=$(cd "$HERE/../../../../.." && pwd)
CHAIN=$ROOT/platform/vdk/compiler/build_chain.sh
UNIT=$ROOT/platform/vdk/compiler/unit/compiler.vtra
PRIMITIVE=unused PRIMITIVE_DEBUG=unused PRIMITIVE_SELFTEST=unused
export PRIMITIVE PRIMITIVE_DEBUG PRIMITIVE_SELFTEST
. "$ROOT/tests/platform/vdk/seed/lib.sh"
t_init chain
D=$T_DIR
[ -f "$CHAIN" ] || { echo "FAIL chain: build_chain.sh not found at $CHAIN"; exit 99; }

# digests <output file> : the sha256 column of the first verification block (three lines "<64 hex>  <path>")
digests() { grep -E '^[0-9a-f]{64}  ' "$1" | awk '{ print $1 }'; }

# ---- the chain itself
sh "$CHAIN" --out "$D/one" > "$D/one.out" 2> "$D/one.err" </dev/null
T_RC=$?
cp "$D/one.err" "$D/err"
t_assert_rc build_chain_succeeds 0
for name in "primitive compiler" "gate programs" "committed unit" "first generation" "second generation" "third generation" "verification"; do
    if grep -q "^== $name" "$D/one.out"; then t_pass "step_named.$name"; else t_fail "step_named.$name" "no line '== $name' in the output"; fi
done
digests "$D/one.out" > "$D/one.sums"
if [ "$(wc -l < "$D/one.sums" | tr -d ' ')" = 3 ] && [ "$(sort -u "$D/one.sums" | wc -l | tr -d ' ')" = 1 ]; then t_pass three_digests_equal; else t_fail three_digests_equal "digests: $(tr '\n' ' ' < "$D/one.sums")"; fi
if grep -q '^OK: first, second and third generation are byte-identical' "$D/one.out"; then t_pass success_line; else t_fail success_line; fi
H=$(sed -n 1p "$D/one.sums")
for g in first_generation second_generation third_generation; do
    if [ "$(sha256sum "$D/one/$g" | cut -d' ' -f1)" = "$H" ]; then t_pass "digest_matches_coreutils.$g"; else t_fail "digest_matches_coreutils.$g" "gate sha256 differs from sha256sum"; fi
    if cmp -s "$D/one/first_generation" "$D/one/$g"; then t_pass "bytes_equal.$g"; else t_fail "bytes_equal.$g" "cmp reports a difference"; fi
done

# ---- determinism of the whole chain: a second run in another directory prints the same digests and builds the same bytes
sh "$CHAIN" --out "$D/two" --arena-mb 24 > "$D/two.out" 2> "$D/two.err" </dev/null
digests "$D/two.out" > "$D/two.sums"
if cmp -s "$D/one.sums" "$D/two.sums"; then t_pass chain_repeatable_digests; else t_fail chain_repeatable_digests "$(tr '\n' ' ' < "$D/two.sums")"; fi
for f in first_generation second_generation third_generation; do
    if cmp -s "$D/one/$f" "$D/two/$f"; then t_pass "chain_repeatable_bytes.$f"; else t_fail "chain_repeatable_bytes.$f"; fi
done
# the printed report differs only in the build directory
sed "s|$D/one|DIR|g" "$D/one.out" > "$D/one.norm"; sed "s|$D/two|DIR|g" "$D/two.out" > "$D/two.norm"
if cmp -s "$D/one.norm" "$D/two.norm"; then t_pass chain_report_deterministic; else t_fail chain_report_deterministic "$(diff "$D/one.norm" "$D/two.norm" | head -n 3 | tr '\n' '|')"; fi
for mb in 17 64; do
    sh "$CHAIN" --out "$D/arena$mb" --arena-mb "$mb" > "$D/arena$mb.out" 2>&1 </dev/null
    digests "$D/arena$mb.out" > "$D/arena$mb.sums"
    if cmp -s "$D/one.sums" "$D/arena$mb.sums"; then t_pass "chain_arena_independent.$mb"; else t_fail "chain_arena_independent.$mb" "digests differ at --arena-mb $mb"; fi
done
env -i PATH="$PATH" sh "$CHAIN" --out "$D/clean" > "$D/clean.out" 2>&1 </dev/null
digests "$D/clean.out" > "$D/clean.sums"
if cmp -s "$D/one.sums" "$D/clean.sums"; then t_pass chain_under_empty_environment; else t_fail chain_under_empty_environment "digests differ under env -i"; fi
( cd / && sh "$CHAIN" --out "$D/elsewhere" > "$D/elsewhere.out" 2>&1 </dev/null )
digests "$D/elsewhere.out" > "$D/elsewhere.sums"
if cmp -s "$D/one.sums" "$D/elsewhere.sums"; then t_pass chain_from_another_directory; else t_fail chain_from_another_directory "digests differ"; fi

# ---- the fixed point under other conditions: the first generation compiles the unit again; every result equals the chain's bytes
G=$D/one/first_generation
CMPF=$D/one/gate/compare_files
SUM=$D/one/gate/sha256sum
same_as_chain() { # <name> <output file>
    if [ ! -f "$2" ]; then t_fail "$1" "no output file"; return; fi
    if "$CMPF" "$2" "$G" > "$D/cmpf.out" 2>&1 && [ "$("$SUM" "$2" | cut -d' ' -f1)" = "$H" ] && cmp -s "$2" "$G"; then t_pass "$1"; else t_fail "$1" "differs from the first generation: $(head -c 100 "$D/cmpf.out")"; fi
    rm -f "$2"
}
env -i "$G" "$UNIT" -o "$D/x.env" --arena-mb 24 >/dev/null 2>&1;  same_as_chain fixed_point.env_empty "$D/x.env"
mkdir -p "$D/other/cwd"; ( cd "$D/other/cwd" && "$G" "$UNIT" -o ../x.cwd --arena-mb 24 >/dev/null 2>&1 ); same_as_chain fixed_point.other_cwd "$D/other/x.cwd"
if setarch "$(uname -m)" -R true >/dev/null 2>&1; then
    setarch "$(uname -m)" -R "$G" "$UNIT" -o "$D/x.aslr" --arena-mb 24 >/dev/null 2>&1; same_as_chain fixed_point.no_address_randomization "$D/x.aslr"
else t_skip fixed_point.no_address_randomization "setarch -R unavailable"; fi
for mb in 17 33 48 64; do "$G" "$UNIT" -o "$D/x.a$mb" --arena-mb "$mb" >/dev/null 2>&1; same_as_chain "fixed_point.arena_$mb" "$D/x.a$mb"; done
for um in 000 022 077 777; do
    ( umask $um; "$G" "$UNIT" -o "$D/x.u$um" --arena-mb 24 >/dev/null 2>&1; chmod 600 "$D/x.u$um" 2>/dev/null; true )
    chmod 600 "$D/x.u$um" 2>/dev/null; same_as_chain "fixed_point.umask_$um" "$D/x.u$um"
done
cp "$UNIT" "$D/other/renamed_source.vtra"; ( cd "$D/other" && "$G" renamed_source.vtra -o x.name --arena-mb 24 >/dev/null 2>&1 ); same_as_chain fixed_point.other_source_name "$D/other/x.name"
# the compiler built by the second generation compiles a program like the first
printf '$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 7 + argc; }\n' > "$D/p.vtra"
"$D/one/third_generation" "$D/p.vtra" -o "$D/p3" >/dev/null 2>&1
"$D/one/primitive/primitive_x86_64" "$D/p.vtra" -o "$D/p0" >/dev/null 2>&1
if cmp -s "$D/p3" "$D/p0"; then t_pass third_generation_matches_primitive_on_a_program; else t_fail third_generation_matches_primitive_on_a_program; fi

# ---- the differential layers with the generations as the compiler under test (the reference is the primitive compiler built by the chain)
PRIM=$D/one/primitive/primitive_x86_64
CANDIDATE=$D/one/first_generation PRIMITIVE=$PRIM sh "$ROOT/tests/platform/vdk/compiler/differential/run.sh" > "$D/diff1.out" 2>&1 </dev/null
if [ $? = 0 ] && tail -1 "$D/diff1.out" | grep -q ' 0 failed'; then t_pass "differential_first_generation: $(tail -1 "$D/diff1.out")"; else t_fail differential_first_generation "$(grep -m3 '^FAIL' "$D/diff1.out" | tr '\n' '|')"; fi
CANDIDATE=$D/one/third_generation PRIMITIVE=$PRIM QUICK=1 sh "$ROOT/tests/platform/vdk/compiler/differential/run.sh" > "$D/diff3.out" 2>&1 </dev/null
if [ $? = 0 ] && tail -1 "$D/diff3.out" | grep -q ' 0 failed'; then t_pass differential_third_generation_quick; else t_fail differential_third_generation_quick "$(grep -m3 '^FAIL' "$D/diff3.out" | tr '\n' '|')"; fi
CANDIDATE=$D/one/third_generation PRIMITIVE=$PRIM FUZZ_ITER=${CHAIN_FUZZ_ITER:-300} FUZZ_SEED=1 sh "$ROOT/tests/platform/vdk/compiler/differential/fuzz.sh" > "$D/fz.out" 2>&1 </dev/null
if [ $? = 0 ] && tail -1 "$D/fz.out" | grep -q ' 0 failed'; then t_pass fuzz_differential_third_generation; else t_fail fuzz_differential_third_generation "$(grep -m3 '^FAIL' "$D/fz.out" | tr '\n' '|')"; fi

# ---- tamper detection: one flipped byte in a copy of the second generation is found (exit 7), the untouched copies pass
flip() { # <source file> <dest file> <offset>
    cp "$1" "$2"
    b=$(od -An -tu1 -j "$3" -N 1 "$1" | tr -d ' ')
    n=$(( (b + 1) % 256 ))
    printf "$(printf '\\%03o' "$n")" | dd of="$2" bs=1 seek="$3" conv=notrunc 2>/dev/null
}
size=$(wc -c < "$D/one/second_generation")
verify() { sh "$CHAIN" --out "$D/verify" --verify-only "$1" "$2" "$3" > "$D/verify.out" 2> "$D/verify.err" </dev/null; echo $?; }
rc=$(verify "$D/one/first_generation" "$D/one/second_generation" "$D/one/third_generation")
[ "$rc" = 0 ] && t_pass verify_only_accepts_identical || t_fail verify_only_accepts_identical "exit $rc"
for spot in "0:first_byte" "200:header_byte" "$((size / 2)):middle_byte" "$((size - 1)):last_byte"; do
    off=${spot%%:*}; label=${spot#*:}
    flip "$D/one/second_generation" "$D/tamper" "$off"
    rc=$(verify "$D/one/first_generation" "$D/tamper" "$D/one/third_generation")
    if [ "$rc" = 7 ] && grep -q 'FAIL' "$D/verify.out" "$D/verify.err"; then t_pass "tamper_second_detected.$label"; else t_fail "tamper_second_detected.$label" "exit $rc"; fi
done
flip "$D/one/first_generation" "$D/tamper" 1000
rc=$(verify "$D/tamper" "$D/one/second_generation" "$D/one/third_generation"); [ "$rc" = 7 ] && t_pass tamper_first_detected || t_fail tamper_first_detected "exit $rc"
flip "$D/one/third_generation" "$D/tamper" 3000
rc=$(verify "$D/one/first_generation" "$D/one/second_generation" "$D/tamper"); [ "$rc" = 7 ] && t_pass tamper_third_detected || t_fail tamper_third_detected "exit $rc"
head -c $((size - 1)) "$D/one/second_generation" > "$D/tamper"
rc=$(verify "$D/one/first_generation" "$D/tamper" "$D/one/third_generation"); [ "$rc" = 7 ] && t_pass truncated_second_detected || t_fail truncated_second_detected "exit $rc"
{ cat "$D/one/second_generation"; printf 'x'; } > "$D/tamper"
rc=$(verify "$D/one/first_generation" "$D/tamper" "$D/one/third_generation"); [ "$rc" = 7 ] && t_pass extended_second_detected || t_fail extended_second_detected "exit $rc"
rc=$(verify "$D/one/first_generation" "$D/missing" "$D/one/third_generation"); [ "$rc" != 0 ] && t_pass missing_file_fails || t_fail missing_file_fails "exit $rc"

# ---- usage errors and a failing build are not reported as success
sh "$CHAIN" --bogus > /dev/null 2>&1 </dev/null; rc=$?; [ "$rc" = 2 ] && t_pass usage_error_status || t_fail usage_error_status "exit $rc"
sh "$CHAIN" --arena-mb 16 > /dev/null 2>&1 </dev/null; rc=$?; [ "$rc" = 2 ] && t_pass arena_out_of_range_status || t_fail arena_out_of_range_status "exit $rc"
sh "$CHAIN" --verify-only a b > /dev/null 2>&1 </dev/null; rc=$?; [ "$rc" = 2 ] && t_pass verify_only_needs_three_files || t_fail verify_only_needs_three_files "exit $rc"

t_summary
