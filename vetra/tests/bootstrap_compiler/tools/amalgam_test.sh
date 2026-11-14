#!/bin/sh
# amalgam_test.sh : unit cases for bootstrap/tools/amalgam.sh (and decls.awk / amalgam_check.awk through it).
# Fixtures are built in a private scratch directory; expected numbers are counted by hand from the fixture text.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"
t_init amalgam
AM=$TOOLS/amalgam.sh

# newcomp <dir> <order lines...>: creates a part directory with a constants table and an order file
newcomp() {
    _d=$1; shift
    mkdir -p "$_d"
    printf 'SL_ONE 1\nSL_TWO 2\nBIG_BUF 4096 * 2\n' > "$_d/constants.tbl"
    : > "$_d/order.txt"
    for _n in "$@"; do echo "$_n" >> "$_d/order.txt"; done
}
# part <dir> <name> <requires> <provides> <body>: writes <dir>/<name>.vtra with a full header
part() {
    printf '# PART %s\n# LEVEL L0\n# REQUIRES %s\n# PROVIDES %s\n%s\n' "$2" "$3" "$4" "$5" > "$1/$2.vtra"
}
am() { _d=$1; shift; t_exec sh "$AM" --dir "$_d" --out "$_d/out.vtra" "$@"; }

BODY_A='$buf[uint8:BIG_BUF] aa_buf;
$fn:"aa_get"(int64 slot) -> int64 { $ret load_i64(aa_buf + slot * 8); }
$fn:"aa_one"() -> int64 { $ret SL_ONE; }'
BODY_B='$fn:"bb_two"() -> int64 { $ret SL_TWO + aa_one(); }'

# ---- basic generation
C=$T_DIR/c1; newcomp "$C" alpha beta
part "$C" alpha none 'aa_*' "$BODY_A"
part "$C" beta alpha 'bb_*' "$BODY_B"
am "$C"
t_assert_rc generate_rc 0
t_assert_exists generate_writes_unit "$C/out.vtra"
t_assert_eq generate_first_line_says_generated "$(sed -n 1p "$C/out.vtra" | cut -c1-25)" '# generated, do not edit:'
if grep -q 'generated, do not edit' "$C/out.vtra"; then t_pass header_phrase; else t_fail header_phrase; fi
t_assert_eq parts_in_header "$(sed -n 3p "$C/out.vtra")" '# parts, in order: alpha beta'
# order of parts: alpha text before beta text
a=$(grep -n 'part: alpha' "$C/out.vtra" | cut -d: -f1); b=$(grep -n 'part: beta' "$C/out.vtra" | cut -d: -f1)
if [ "$a" -lt "$b" ]; then t_pass order_follows_order_file; else t_fail order_follows_order_file "alpha at $a beta at $b"; fi
# constants are substituted, buffer size is an evaluated expression
if grep -q 'aa_buf;' "$C/out.vtra" && grep -q 'uint8:8192\] aa_buf' "$C/out.vtra" && grep -q 'ret 1;' "$C/out.vtra" && ! grep -q 'SL_ONE;' "$C/out.vtra"; then t_pass constants_substituted; else t_fail constants_substituted; fi
# swapping the order file changes the output order only (beta requires alpha, so swapping must be rejected instead)
printf 'beta\nalpha\n' > "$C/order.txt"
am "$C"; t_assert_rc requires_must_be_earlier 1
t_assert_err_re requires_message 'part beta requires alpha, which is not earlier'
printf 'alpha\nbeta\n' > "$C/order.txt"

# ---- determinism, check mode
cp "$C/out.vtra" "$T_DIR/first.vtra"
am "$C"; t_assert_rc regenerate_rc 0
t_assert_cmp deterministic_output "$T_DIR/first.vtra" "$C/out.vtra"
am "$C" --check; t_assert_rc check_up_to_date 0
t_assert_out_re check_says_up_to_date 'up to date'
printf '# edit\n' >> "$C/beta.vtra"
am "$C" --check; t_assert_rc check_detects_stale_after_part_edit 1
t_assert_err_re check_stale_message 'stale'
am "$C"; am "$C" --check; t_assert_rc check_ok_after_regenerate 0
printf '# tampered\n' >> "$C/out.vtra"
am "$C" --check; t_assert_rc check_detects_hand_edit_of_unit 1
rm -f "$C/out.vtra"
am "$C" --check; t_assert_rc check_missing_unit 1
t_assert_err_re check_missing_message 'missing'
am "$C" --budget; t_assert_rc budget_mode_rc 0
t_assert_absent budget_mode_writes_nothing "$C/out.vtra"
printf 'SL_ONE 5\nSL_TWO 2\nBIG_BUF 4096 * 2\n' > "$C/constants.tbl"
am "$C"; cp "$C/out.vtra" "$T_DIR/c1_new.vtra"
printf 'SL_ONE 1\nSL_TWO 2\nBIG_BUF 4096 * 2\n' > "$C/constants.tbl"
am "$C" --check; t_assert_rc check_detects_constants_change 1

# ---- budget numbers (hand counted): alpha = buf aa_buf + 2 fns, params slot -> 1; beta = 1 fn
am "$C" --budget
t_assert_out_re budget_counts 'functions=3 structs=0 buffers=1 fields=0 params=1 locals=0 globals=4 estimated=5'
t_assert_out_re budget_line 'symbol budget: 5 of 32768 live symbols'
am "$C" --budget --arena-mb 17
t_assert_out_re ceiling_at_default_arena 'symbol budget: 5 of 16384 live symbols'
am "$C" --budget --arena-mb 33
t_assert_out_re ceiling_at_arena_33 'of 16384 live symbols'
am "$C" --budget --arena-mb 34
t_assert_out_re ceiling_at_arena_34 'of 32768 live symbols'
am "$C" --budget --arena-mb 17
t_assert_out_re source_cap_at_default_arena 'of 4194304 bytes'
am "$C" --budget --arena-mb 32
t_assert_out_re source_cap_at_arena_32 'of 7897088 bytes'

# counting of structs, fields, locals and multi-line signatures
C2=$T_DIR/c2; newcomp "$C2" gamma
part "$C2" gamma none 'gm_*,Gm_*' '$struct: Gm_args { int64 x; ptr y;
  int64 z; }
$fn:"gm_first"(int64 a1,
    ptr b1) -> int64 {
    $var: int64 i <- 0;
    /? $var: int64 hidden <- 1; ?/
    $if (i) { $var: int64 j <- 2; }
    $ret "$var: int64 s <- 3;" ;
}
$buf[uint8:16] gm_tmp;'
am "$C2" --budget
t_assert_out_re budget_struct_fields_locals 'functions=1 structs=1 buffers=1 fields=3 params=2 locals=2 globals=3 estimated=10'

# ---- checks
C3=$T_DIR/c3; newcomp "$C3" alpha beta
part "$C3" alpha none 'aa_*,bb_*' '$fn:"aa_dup"() -> int64 { $ret 1; }'
part "$C3" beta alpha 'bb_*,aa_*' '$fn:"aa_dup"() -> int64 { $ret 2; }'
am "$C3"; t_assert_rc duplicate_function_across_parts 1
t_assert_err_re duplicate_names_both_parts "duplicate name 'aa_dup': part alpha line [0-9]+ and part beta line [0-9]+"
t_assert_absent duplicate_writes_nothing "$C3/out.vtra"
part "$C3" beta alpha 'bb_*,aa_*' '$buf[uint8:8] aa_dup;'
am "$C3"; t_assert_rc duplicate_function_vs_buffer 1
part "$C3" beta alpha 'bb_*,aa_*' '$struct: aa_dup { int64 q; }'
am "$C3"; t_assert_rc duplicate_function_vs_struct 1
part "$C3" alpha none 'aa_*,bb_*' '$fn:"aa_x"() -> int64 { $ret 1; }
$fn:"aa_x"() -> int64 { $ret 2; }'
part "$C3" beta alpha 'bb_*' '$fn:"bb_y"() -> int64 { $ret 3; }'
am "$C3"; t_assert_rc duplicate_within_one_part 1

C4=$T_DIR/c4; newcomp "$C4" alpha
part "$C4" alpha none 'aa_*' '$fn:"aa_f"(int64 aa_f) -> int64 { $ret 1; }'
am "$C4"; t_assert_rc local_named_like_global 1
t_assert_err_re local_shadow_message "parameter 'aa_f' of aa_f"

part "$C4" alpha none 'zz_*' '$fn:"aa_f"() -> int64 { $ret 1; }'
am "$C4"; t_assert_rc provides_prefix_mismatch 1
t_assert_err_re provides_message "name 'aa_f' .* does not match the part's PROVIDES"

printf '# PART alpha\n# REQUIRES none\n$fn:"aa_f"() -> int64 { $ret 1; }\n' > "$C4/alpha.vtra"
am "$C4"; t_assert_rc missing_provides_header 1
t_assert_err_re missing_provides_message 'missing header field PROVIDES'
printf '# PROVIDES aa_*\n# REQUIRES none\n$fn:"aa_f"() -> int64 { $ret 1; }\n' > "$C4/alpha.vtra"
am "$C4"; t_assert_rc missing_part_header 1
t_assert_err_re missing_part_message 'missing header field PART'
printf '# PART other\n# REQUIRES none\n# PROVIDES aa_*\n$fn:"aa_f"() -> int64 { $ret 1; }\n' > "$C4/alpha.vtra"
am "$C4"; t_assert_rc part_name_mismatch 1
t_assert_err_re part_mismatch_message 'PART is other, expected alpha'
printf '# PART alpha\n# LEVEL L9\n# REQUIRES none\n# PROVIDES aa_*\n' > "$C4/alpha.vtra"
am "$C4"; t_assert_rc bad_level 1
printf '# PART alpha\n# REQUIRES ghost\n# PROVIDES aa_*\n' > "$C4/alpha.vtra"
am "$C4"; t_assert_rc requires_unknown_part 1
t_assert_err_re requires_unknown_message 'requires unknown part ghost'
printf '# PART alpha\n# REQUIRES none\n# PROVIDES aa_*\n# PART alpha\n' > "$C4/alpha.vtra"
am "$C4"; t_assert_rc repeated_header_field 1
printf '# PART alpha\n# REQUIRES none\n# PROVIDES nounderscore\n' > "$C4/alpha.vtra"
am "$C4"; t_assert_rc bad_provides_pattern 1

part "$C4" alpha none 'aa_*' '$fn:"aa_f"() -> int64 { $ret MISSING_CONST; }'
am "$C4"; t_assert_rc unknown_constant_in_part 1
t_assert_err_re unknown_constant_message 'unknown constant MISSING_CONST'
t_assert_absent unknown_constant_writes_nothing "$C4/out.vtra"

printf 'alpha\nalpha\n' > "$C4/order.txt"
part "$C4" alpha none 'aa_*' '$fn:"aa_f"() -> int64 { $ret 1; }'
am "$C4"; t_assert_rc part_listed_twice 1
printf 'alpha\nmissing\n' > "$C4/order.txt"
am "$C4"; t_assert_rc order_names_missing_file 1
t_assert_err_re missing_file_message 'part file not found'
printf '# only comments\n\n' > "$C4/order.txt"
am "$C4"; t_assert_rc empty_order_file 1
printf 'Bad-Name\n' > "$C4/order.txt"
am "$C4"; t_assert_rc bad_part_name_in_order 1
rm -f "$C4/order.txt"
am "$C4"; t_assert_rc missing_order_file 1
t_exec sh "$AM" --bogus; t_assert_rc usage_error 2
t_exec sh "$AM" --arena-mb 12; t_assert_rc arena_out_of_range 2
t_exec sh "$AM" --arena-mb x; t_assert_rc arena_not_number 2

# ---- over budget
C5=$T_DIR/c5; newcomp "$C5" many
awk 'BEGIN {
    print "# PART many\n# REQUIRES none\n# PROVIDES mn_*"
    for (i = 0; i < 9000; i++) printf "$fn:\"mn_f%d\"(int64 a, int64 b) -> int64 { $ret a; }\n", i
}' > "$C5/many.vtra"
am "$C5" --budget --arena-mb 17
t_assert_rc over_symbol_ceiling_default_arena 1
t_assert_err_re over_ceiling_message 'over the symbol ceiling: 27000 > 16384'
am "$C5" --budget --arena-mb 48
t_assert_rc same_unit_fits_larger_arena 0
t_assert_err_re warning_above_eighty_percent 'above 80%'
C6=$T_DIR/c6; newcomp "$C6" wide
awk 'BEGIN {
    print "# PART wide\n# REQUIRES none\n# PROVIDES wd_*"
    s = "# padding padding padding padding padding padding padding padding padding padding padding padding padding\n"
    for (i = 0; i < 40000; i++) printf "%s", s
}' > "$C6/wide.vtra"
am "$C6" --budget --arena-mb 17
t_assert_rc over_source_cap 1
t_assert_err_re over_source_message 'over the source region'
am "$C6" --budget --arena-mb 48
t_assert_rc source_fits_larger_arena 0

# ---- the committed tree: generated unit is current, and the toolchain proof compiles and runs with the primitive compiler
t_exec sh "$AM" --check
t_assert_rc committed_unit_is_current 0
if t_primitive; then
    cat "$ROOT/bootstrap/src/bootstrap_compiler.vtra" > "$T_DIR/proof.vtra"
    cat >> "$T_DIR/proof.vtra" <<'VT'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    st_init(argc, 0);
    st_flag_set(2);
    st_flag_set(8);
    $if (st_flag(10) == 0) { $ret 1; }
    $if (st_flag(4)) { $ret 2; }
    st_set(20, 7);
    $ret st_get(20) + st_get(1) * 10;
}
VT
    t_exec "$PRIMITIVE" "$T_DIR/proof.vtra" -o "$T_DIR/proof" --arena-mb 48
    t_assert_rc primitive_compiles_generated_unit 0
    t_exec "$T_DIR/proof" a b
    t_assert_rc compiled_state_part_runs 37
else
    t_skip primitive_compiles_generated_unit "primitive compiler unavailable"
fi
t_summary
