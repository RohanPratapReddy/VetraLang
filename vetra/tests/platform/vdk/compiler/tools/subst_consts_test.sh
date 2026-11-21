#!/bin/sh
# subst_consts_test.sh : unit cases for platform/vdk/tools/subst_consts.awk. Expected outputs are written by hand (independent oracle);
# every case runs under every awk implementation found (awk, gawk, mawk) and must give the same result.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"
t_init subst_consts
AWKSRC=$TOOLS/subst_consts.awk
AWKS=awk
for a in gawk mawk original-awk; do command -v "$a" >/dev/null 2>&1 && AWKS="$AWKS $a"; done

# run_awk <awk> <table file> <input file> [extra awk args]: result in $T_DIR/out, $T_DIR/err, $T_RC
run_awk() {
    _a=$1; _t=$2; _i=$3; shift 3
    t_exec "$_a" -f "$AWKSRC" -v table="$_t" "$@" "$_i"
}
mk() { printf '%s\n' "$2" > "$T_DIR/$1"; }

# ok <name> <table text> <input text> <expected output>
ok() {
    mk tbl "$2"; mk in "$3"
    for a in $AWKS; do
        run_awk "$a" "$T_DIR/tbl" "$T_DIR/in"
        if [ "$T_RC" != 0 ]; then t_fail "$1[$a]" "rc $T_RC: $(head -c 300 "$T_DIR/err" | tr '\n' '|')"; continue; fi
        t_assert_out_is "$1[$a]" "$4"
    done
}
# bad <name> <table text> <input text> <stderr regex>
bad() {
    mk tbl "$2"; mk in "$3"
    for a in $AWKS; do
        run_awk "$a" "$T_DIR/tbl" "$T_DIR/in"
        if [ "$T_RC" != 1 ]; then t_fail "$1[$a]" "rc $T_RC, want 1"; continue; fi
        t_assert_err_re "$1[$a]" "$4"
    done
}

ok decimal_value 'TK_A 7' 'x <- TK_A + 1;' 'x <- 7 + 1;'
ok hex_stays_hex 'MASK 0xFF' 'y <- v & MASK;' 'y <- v & 0xFF;'
ok binary_stays 'BITS 0b1010' 'z <- BITS;' 'z <- 0b1010;'
ok char_to_decimal "CA 'A'
CN '\\n'
CX '\\x41'
CQ '\\''" 'CA CN CX CQ' '65 10 65 39'
ok expr_add_sub_mul 'NN (2 + 3) * 4 - 1' 'q <- NN;' 'q <- 19;'
ok expr_shift_or 'FF1 1 <&s 4 | 1 <&s 1' 'f <- FF1;' 'f <- 18;'
ok expr_shift_right_and 'GG (0xFF00 >&s 8) & 0x0F' 'g <- GG;' 'g <- 15;'
ok expr_precedence 'PP 1 + 2 * 3 <&s 1' 'p <- PP;' 'p <- 14;'
ok expr_refs_earlier 'A1 5
B1 A1 * 2
C1 B1 + A1' 'c <- C1;' 'c <- 15;'
ok negative_parenthesised 'NEG 0 - 5' 'n <- NEG * 2;' 'n <- (-5) * 2;'
ok negative_literal_expr 'NEG2 -9' 'n <- NEG2;' 'n <- (-9);'
ok alias_keeps_text 'BASE 0x10
ALIAS BASE' 'a <- ALIAS;' 'a <- 0x10;'
ok underscore_digits 'MILLION 1_000_000 + 0' 'm <- MILLION;' 'm <- 1000000;'
ok string_literal_skipped 'TK_A 7' 'p("TK_A and \"TK_A\" ok", TK_A);' 'p("TK_A and \"TK_A\" ok", 7);'
ok hash_comment_skipped 'TK_A 7' 'x <- TK_A; # TK_A UNKNOWN_WORD' 'x <- 7; # TK_A UNKNOWN_WORD'
ok hash_inside_string_is_code 'TK_A 7' 'p("#"); TK_A;' 'p("#"); 7;'
ok block_comment_inline 'TK_A 7' 'a /? TK_A BOGUS ?/ TK_A' 'a /? TK_A BOGUS ?/ 7'
ok block_comment_multiline 'TK_A 7' 'a /? one
TK_A BOGUS # still comment
?/ TK_A' 'a /? one
TK_A BOGUS # still comment
?/ 7'
ok block_comment_not_ended_by_hash 'TK_A 7' '/? x # ?/ TK_A' '/? x # ?/ 7'
ok mixed_case_untouched 'TK_A 7' 'Lx_args st_get x86_64 Tk_A tK_A _TK_A uint8' 'Lx_args st_get x86_64 Tk_A tK_A _TK_A uint8'
ok no_partial_match 'TK_A 7
TK_AB 8' 'TK_A TK_AB' '7 8'
ok single_capital_not_constant 'TK_A 7' 'A B Z q' 'A B Z q'
ok number_words_untouched 'FF 9' 'v <- 0xFF + 1ABC + 0b1;' 'v <- 0xFF + 1ABC + 0b1;'
ok intrinsics_untouched 'TK_A 7' '$sys_exit(TK_A); $fn:"x_y"() { }' '$sys_exit(7); $fn:"x_y"() { }'
ok allow_directive 'TK_A 7
@allow ERR_BOOT_002' 'ERR_BOOT_002 TK_A' 'ERR_BOOT_002 7'
ok group_distinct_values '@group g
K1 0
K2 1
@end
K3 1' 'K1 K2 K3' '0 1 1'
ok big_literal_verbatim 'FNV 14695981039346656037' 'h <- FNV;' 'h <- 14695981039346656037;'
ok table_comments_and_blank '# top comment

TK_A 7   # trailing
# middle
TK_B 8' 'TK_A TK_B' '7 8'
ok char_hash_in_table "HASHCH '#'   # the hash sign" 'v <- HASHCH;' 'v <- 35;'
ok empty_input 'TK_A 7' '' ''
ok lines_preserved 'TK_A 7' 'a
TK_A

TK_A b' 'a
7

7 b'

# --- errors
bad unknown_constant 'TK_A 7' 'x <- TK_B;' 'in:1: unknown constant TK_B'
bad unknown_reports_line 'TK_A 7' 'ok;
TK_A;
FOO_BAR;' 'in:3: unknown constant FOO_BAR'
bad unknown_in_expression_table 'BB 1 + AA' '' 'tbl:1: unknown constant .AA. in expression'
bad duplicate_constant 'TK_A 7
TK_A 8' '' 'tbl:2: duplicate constant TK_A'
bad bad_table_line 'lower 7' '' 'tbl:1: expected .NAME VALUE.'
bad single_letter_name 'X 7' '' 'tbl:1: expected'
bad missing_value 'TK_A' '' 'tbl:1: expected|has no value'
bad group_duplicate_value '@group g
K1 3
K2 1 + 2' '' 'repeats the value of K1 in group g'
bad bad_token_in_value 'TK_A 3 $ 4' '' 'unexpected'
bad bad_number 'TK_A 0xZZ' '' "bad number"
bad unterminated_paren 'TK_A (1 + 2' '' "missing"
bad shift_out_of_range 'TK_A 1 <&s 63' '' 'shift count out of range'
bad overflow_expression 'TK_A 4294967296 * 4294967296' '' 'overflows 2\^53'
bad big_in_expression 'FNV 14695981039346656037 + 1' '' 'overflows|2\^53 or more'
bad big_reference_in_expression 'FNV 14695981039346656037
XX FNV + 1' '' 'too large'
bad negative_bit_operation 'TK_A (0 - 1) | 1' '' 'negative'
bad unknown_directive '@bogus x' '' 'unknown directive'
bad unterminated_block_comment 'TK_A 7' 'a /? never closed
TK_A' 'unterminated block comment'
bad unknown_after_known 'TK_A 7' 'TK_A TK_B TK_C' 'in:1: unknown constant TK_B'

# missing table / missing -v table
t_exec awk -f "$AWKSRC" -v table="$T_DIR/nonexistent.tbl" "$T_DIR/in"
t_assert_rc missing_table_file 1
t_assert_err_re missing_table_message 'cannot read table'
t_exec awk -f "$AWKSRC" "$T_DIR/in"
t_assert_rc missing_table_option 1

# allow file option
mk tbl 'TK_A 7'; mk in 'ERR_X TK_A'; printf '# words\nERR_X   # allowed\n' > "$T_DIR/allow"
run_awk awk "$T_DIR/tbl" "$T_DIR/in" -v allow="$T_DIR/allow"
t_assert_rc allow_file_rc 0
t_assert_out_is allow_file_output 'ERR_X 7'
run_awk awk "$T_DIR/tbl" "$T_DIR/in"
t_assert_rc allow_file_absent_rejects 1

# multi-file input: block comment state must not leak between awk runs (one run per part), output order = argument order
mk tbl 'TK_A 7'; mk f1 'TK_A'; mk f2 'TK_A TK_A'
t_exec awk -f "$AWKSRC" -v table="$T_DIR/tbl" "$T_DIR/f1" "$T_DIR/f2"
t_assert_out_is multi_file_input '7
7 7'

# determinism: byte-identical output on repeated runs and across awk implementations
mk tbl 'TK_A 7
SH 1 <&s 12
CH '"'"'z'"'"''; mk in 'a TK_A SH CH "s" # c
TK_A /? x
y ?/ SH'
first=
for a in $AWKS; do
    for n in 1 2; do
        run_awk "$a" "$T_DIR/tbl" "$T_DIR/in"
        cp "$T_DIR/out" "$T_DIR/det.$a.$n"
    done
    t_assert_cmp "deterministic_repeat[$a]" "$T_DIR/det.$a.1" "$T_DIR/det.$a.2"
    if [ -z "$first" ]; then first=$T_DIR/det.$a.1; else t_assert_cmp "same_across_awks[$a]" "$first" "$T_DIR/det.$a.1"; fi
done

# the real constants table of the compiler parts is accepted and defines the names the state part uses
t_exec awk -f "$AWKSRC" -v table="$ROOT/platform/vdk/compiler/parts/constants.tbl" "$ROOT/platform/vdk/compiler/parts/foundation/runtime/state.vtra"
t_assert_rc real_table_accepts_state_part 0
grep -v '^#' "$T_DIR/out" > "$T_DIR/code"; if grep -Eq 'SL_|ST_BYTES' "$T_DIR/code"; then t_fail real_table_leaves_no_names; else t_pass real_table_leaves_no_names; fi
t_summary
