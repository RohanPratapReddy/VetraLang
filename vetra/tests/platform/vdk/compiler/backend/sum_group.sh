# sum_group.sh : the payload enum groups of the backend layer (sourced by aggregate_group.sh inside its `AGG_OK` branch; uses AGGD, AGGDRIVER, AO, HERE,
# PLEN, T_DIR, agg_split, agg_run, t_pass, t_fail). Every expectation comes from GNU as (asm_oracle.sh), never from the compiler parts.
#   sum/<name>      a hook or tree script of sum/cases.txt through the driver == its assembly listing assembled by as, prelude included; the format is that of
#                   aggregate/cases.txt, the macro @head being init, lang 2, feat ffffe000 (bits 13 to 31), fn_begin 1 1; the trees use a struct type of the
#                   size and alignment of the enum (the layout part of level 2 is tested by its own layer) or `ty NAME sum SIZE ALIGN`
#   sum_off/<name>  below level 2, without the feature bits of level 2 and with other bits only, no hook or walker of level 2 emits anything; each of the
#                   bits 25 to 31 switches the hooks on
# SUM_ONLY=1 runs this group alone (the ladder, memory and aggregate groups are skipped).
AGG_LANG=2
AGG_FEAT=ffffe000
rm -rf "$AGGD/s"; agg_split "${SUM_CASES:-$HERE/sum/cases.txt}" "$AGGD/s"
AGG_LANG=1
AGG_FEAT=1ffe000
agg_run "$AGGD/s" sum
# ---- off: no hook of level 2 emits below level 2, without a sum feature bit, or for a node of another kind
cat > "$AGGD/sumoff.body" <<'BODY'
slots 4
u_tag_store 0 2 1
u_match_open
u_match_slot 3
u_arm_test 1 1
u_bind 3 8 @i64 1 1
u_arm_exit
u_patch
u_match_close
BODY
printf 'init\nfn_begin 1 1\nint 0\nret 0\nfn_end 0\nfinish\n' > "$AGGD/sumbase.hooks"
"$AGGDRIVER" "$AGGD/sumbase.hooks" - --dump-code > "$AGGD/sumbase.out" 2> /dev/null < /dev/null
sum_off_case() { # name lang feat
    { printf 'init\nlang %s\nfeat %s\nfn_begin 1 1\n' "$2" "$3"; cat "$AGGD/sumoff.body"; printf 'int 0\nret 0\nfn_end 0\nfinish\n'; } > "$AGGD/sumoff.hooks"
    printf 'init\nlang %s\nfeat %s\nfn_begin 1 1\nslots 4\nint 0\nret 0\nfn_end 0\nfinish\n' "$2" "$3" > "$AGGD/sumref.hooks"
    "$AGGDRIVER" "$AGGD/sumref.hooks" - --dump-code > "$AGGD/sumref.out" 2> /dev/null < /dev/null
    "$AGGDRIVER" "$AGGD/sumoff.hooks" - --dump-code > "$AGGD/sumoff.out" 2> "$AGGD/sumoff.err" < /dev/null
    if cmp -s "$AGGD/sumoff.out" "$AGGD/sumref.out"; then t_pass "sum_off/$1"; else t_fail "sum_off/$1" "code emitted: $(head -c 200 "$AGGD/sumoff.err")"; fi
}
sum_off_case below_level_two 1 ffffe000
sum_off_case level_zero 0 ffffe000
sum_off_case no_sum_feature_bits 2 1ffe000
sum_off_case other_bits_only 2 1fffffe
for bit in 25 26 27 28 29 30 31; do
    mask=$(awk -v b=$bit 'BEGIN { printf "%x", 2 ^ b }')
    printf 'init\nlang 2\nfeat %s\nfn_begin 1 1\nslots 2\nu_tag_store 0 2 1\nfn_end 0\nfinish\n' "$mask" > "$AGGD/bit.hooks"
    "$AGGDRIVER" "$AGGD/bit.hooks" - --dump-code > "$AGGD/bit.out" 2> /dev/null < /dev/null
    if tr -d '\n ' < "$AGGD/bit.out" | grep -q 488d45f0b9010000008908; then t_pass "sum_off/feature_bit_$bit"; else t_fail "sum_off/feature_bit_$bit" "the tag store is missing with bit $bit"; fi
done
