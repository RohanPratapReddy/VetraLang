#!/bin/sh
# gen_cases.sh : (re)creates the lexer test files in this directory.  Run it only to REGENERATE the cases
# (`sh gen_cases.sh`); run.sh never calls it.  The expected outputs below are written by hand; the only
# computed values are the FNV-1a 64 identifier hashes, produced by the independent shell implementation `fnv`
# (known answer FNV("a") = af63dc4c8601ec8c) -- not by the compiler under test.
#   NAME.vtra   source        NAME.tok   expected --dump-tokens stdout (exit 0)
#   NAME.err    expected stderr line (exit 1)        NAME.flags   extra command line options
set -eu
D=$(cd "$(dirname "$0")" && pwd)
cd "$D"
rm -f ./*.vtra ./*.tok ./*.err ./*.flags

fnv() {
    h=-3750763034362895579
    s=$1
    while [ -n "$s" ]; do
        c=${s%"${s#?}"}
        s=${s#?}
        o=$(printf '%d' "'$c")
        h=$(( (h ^ o) * 1099511628211 ))
    done
    printf '%016x' "$h"
}
# expand: replace "@H:word" by 0x<fnv(word)> (one per line)
expand() {
    while IFS= read -r l; do
        case $l in
        *'@H:'*)
            pre=${l%%@H:*}
            rest=${l#*@H:}
            w=${rest%% *}
            post=${rest#"$w"}
            printf '%s0x%s%s\n' "$pre" "$(fnv "$w")" "$post"
            ;;
        *) printf '%s\n' "$l" ;;
        esac
    done
}
# ok NAME 'printf-format source' [flags]  < expected tokens
ok() {
    printf -- "$2" > "$1.vtra"
    if [ -n "${3:-}" ]; then printf '%s\n' "$3" > "$1.flags"; fi
    expand > "$1.tok"
}
# bad NAME 'printf-format source' 'message' LINE [flags]
bad() {
    printf -- "$2" > "$1.vtra"
    printf '[ERR_BOOT_001] %s (%s.vtra:%s)\n' "$3" "$1" "$4" > "$1.err"
    if [ -n "${5:-}" ]; then printf '%s\n' "$5" > "$1.flags"; fi
}
M_NUL="NUL byte in source"
M_BCOM="unterminated block comment"
M_STRU="unterminated string literal"
M_STNL="newline in string literal"
M_ESC="invalid escape sequence in string literal"
M_IDL="identifier longer than 60 bytes"
M_DUN="dunder identifier (__x__) is not allowed in Vetra-0"
M_KW='unknown $-keyword'
M_NUM="malformed integer literal"
M_OVF="integer literal does not fit in 64 bits"
M_SLASH="'/' is not an operator in Vetra-0; use // for floor division"
M_EQ="'=' is not an operator in Vetra-0; use <- to assign and == to compare"
M_CHR="invalid character in source"
M_HI="non-ASCII byte outside a string literal or comment"

# ---- keywords (18) --------------------------------------------------------------------------------
for p in struct:STRUCT fn:FN var:VAR buf:BUF if:IF else:ELSE while:WHILE break:BREAK continue:CONTINUE ret:RET \
         sys_open:SYS_OPEN sys_read:SYS_READ sys_write:SYS_WRITE sys_close:SYS_CLOSE sys_mmap:SYS_MMAP sys_exit:SYS_EXIT; do
    w=${p%%:*}; k=${p#*:}
    printf 'KW_%s 1\nEOF 2\n' "$k" | ok "kw_$w" "\$$w\n"
done
printf 'KW_TRUE 1\nEOF 2\n' | ok kw_true 'true\n'
printf 'KW_FALSE 1\nEOF 2\n' | ok kw_false 'false\n'

# ---- every operator and punctuator on its own (32) --------------------------------------------------
opc() { # name source KIND
    printf 'OP_%s 1\nEOF 2\n' "$3" | ok "op_$1" "$2\n"
}
opc plus '+' PLUS
opc minus '-' MINUS
opc star '*' STAR
opc floordiv '//' FLOORDIV
opc percent '%%' PERCENT
opc amp '&' AMP
opc pipe '|' PIPE
opc caret '^' CARET
opc tilde '~' TILDE
opc shl '<&s' SHL
opc shr '>&s' SHR
opc eq '==' EQ
opc ne '!=' NE
opc lt '<' LT
opc le '<=' LE
opc gt '>' GT
opc ge '>=' GE
opc andand '&&' ANDAND
opc oror '||' OROR
opc bang '!' BANG
opc assign '<-' ASSIGN
opc arrow '->' ARROW
opc lparen '(' LPAREN
opc rparen ')' RPAREN
opc lbrace '{' LBRACE
opc rbrace '}' RBRACE
opc lbrack '[' LBRACK
opc rbrack ']' RBRACK
opc comma ',' COMMA
opc semi ';' SEMI
opc colon ':' COLON
opc dot '.' DOT

# ---- longest match and adjacency --------------------------------------------------------------------
ok lm_shifts_two_compares 'a << b >> c\n' <<'EOF'
IDENT 1 @H:a a
OP_LT 1
OP_LT 1
IDENT 1 @H:b b
OP_GT 1
OP_GT 1
IDENT 1 @H:c c
EOF 2
EOF
ok lm_unspaced_all 'a<-b->c<=d>=e<&sf>&sg//h\n' <<'EOF'
IDENT 1 @H:a a
OP_ASSIGN 1
IDENT 1 @H:b b
OP_ARROW 1
IDENT 1 @H:c c
OP_LE 1
IDENT 1 @H:d d
OP_GE 1
IDENT 1 @H:e e
OP_SHL 1
IDENT 1 @H:f f
OP_SHR 1
IDENT 1 @H:g g
OP_FLOORDIV 1
IDENT 1 @H:h h
EOF 2
EOF
ok lm_shl_amp_no_s '<& <&x >&\n' <<'EOF'
OP_LT 1
OP_AMP 1
OP_LT 1
OP_AMP 1
IDENT 1 @H:x x
OP_GT 1
OP_AMP 1
EOF 2
EOF
ok lm_shl_uppercase_s '<&S\n' <<'EOF'
OP_LT 1
OP_AMP 1
IDENT 1 @H:S S
EOF 2
EOF
ok lm_triple_lt '<<<\n' <<'EOF'
OP_LT 1
OP_LT 1
OP_LT 1
EOF 2
EOF
ok lm_lt_lt_minus '<<-\n' <<'EOF'
OP_LT 1
OP_ASSIGN 1
EOF 2
EOF
ok lm_minus_arrow '-->\n' <<'EOF'
OP_MINUS 1
OP_ARROW 1
EOF 2
EOF
ok lm_assign_then_minus '<--\n' <<'EOF'
OP_ASSIGN 1
OP_MINUS 1
EOF 2
EOF
ok lm_triple_amp '&&&\n' <<'EOF'
OP_ANDAND 1
OP_AMP 1
EOF 2
EOF
ok lm_triple_pipe '|||\n' <<'EOF'
OP_OROR 1
OP_PIPE 1
EOF 2
EOF
ok lm_bang_bang_ne '!!=\n' <<'EOF'
OP_BANG 1
OP_NE 1
EOF 2
EOF
ok lm_ge_then_gt '>=>\n' <<'EOF'
OP_GE 1
OP_GT 1
EOF 2
EOF
ok lm_le_then_minus '<=-\n' <<'EOF'
OP_LE 1
OP_MINUS 1
EOF 2
EOF
ok lm_floordiv_spaced '// //\n' <<'EOF'
OP_FLOORDIV 1
OP_FLOORDIV 1
EOF 2
EOF
ok lm_eq_eq_ne '==!=\n' <<'EOF'
OP_EQ 1
OP_NE 1
EOF 2
EOF
ok lm_dot_chain 'a.b.c\n' <<'EOF'
IDENT 1 @H:a a
OP_DOT 1
IDENT 1 @H:b b
OP_DOT 1
IDENT 1 @H:c c
EOF 2
EOF
bad lm_slash_lone_after_floordiv '///\n' "$M_SLASH" 1
bad lm_assign_lone 'a = b\n' "$M_EQ" 1
bad lm_slash_between_idents 'a / b\n' "$M_SLASH" 1
bad lm_slash_eof '/' "$M_SLASH" 1
bad lm_slash_then_newline 'x\n/\n' "$M_SLASH" 2
bad lm_slash_space_slash '/ /\n' "$M_SLASH" 1
bad lm_qmark '?\n' "$M_CHR" 1
bad lm_backslash 'a \\ b\n' "$M_CHR" 1
bad lm_at '@\n' "$M_CHR" 1
bad lm_backtick '`\n' "$M_CHR" 1
bad lm_single_quote "'a'\n" "$M_CHR" 1
ok lm_double_colon_then_eqs 'a::b ==\n== ' <<'EOF'
IDENT 1 @H:a a
OP_COLON 1
OP_COLON 1
IDENT 1 @H:b b
OP_EQ 1
OP_EQ 2
EOF 2
EOF

# ---- integer literals ---------------------------------------------------------------------------------
ok int_zero '0\n' <<'EOF'
INT 1 0
EOF 2
EOF
ok int_decimals '1 42 1234567890\n' <<'EOF'
INT 1 1
INT 1 42
INT 1 1234567890
EOF 2
EOF
ok int_leading_zeros '007 0000 09\n' <<'EOF'
INT 1 7
INT 1 0
INT 1 9
EOF 2
EOF
ok int_max_i_sixty_four '9223372036854775807\n' <<'EOF'
INT 1 9223372036854775807
EOF 2
EOF
ok int_two_pow_sixty_three '9223372036854775808\n' <<'EOF'
INT 1 9223372036854775808
EOF 2
EOF
ok int_max_u_sixty_four '18446744073709551615\n' <<'EOF'
INT 1 18446744073709551615
EOF 2
EOF
ok int_dec_near_wrap '18446744073709551614 9223372036854775809\n' <<'EOF'
INT 1 18446744073709551614
INT 1 9223372036854775809
EOF 2
EOF
bad int_two_pow_sixty_four_rejected '18446744073709551616\n' "$M_OVF" 1
bad int_dec_huge_rejected '99999999999999999999999\n' "$M_OVF" 1
bad int_dec_overflow_line_three 'a\nb\n  18446744073709551620\n' "$M_OVF" 3
bad int_dec_twenty_digits_overflow '100000000000000000000\n' "$M_OVF" 1
ok int_hex '0x0 0xff 0xFF 0xaB 0x10\n' <<'EOF'
INT 1 0
INT 1 255
INT 1 255
INT 1 171
INT 1 16
EOF 2
EOF
ok int_hex_max '0xFFFFFFFFFFFFFFFF\n' <<'EOF'
INT 1 18446744073709551615
EOF 2
EOF
ok int_hex_seven_fff '0x7FFF_FFFF_FFFF_FFFF\n' <<'EOF'
INT 1 9223372036854775807
EOF 2
EOF
ok int_hex_eight_thousand '0x8000_0000_0000_0000\n' <<'EOF'
INT 1 9223372036854775808
EOF 2
EOF
ok int_hex_leading_zeros '0x0000000000000000000000FF\n' <<'EOF'
INT 1 255
EOF 2
EOF
ok int_hex_deadbeef '0xdead_beef\n' <<'EOF'
INT 1 3735928559
EOF 2
EOF
bad int_hex_overflow_underscore '0x1_0000_0000_0000_0000\n' "$M_OVF" 1
bad int_hex_overflow_seventeen_digits '0x10000000000000000\n' "$M_OVF" 1
bad int_hex_overflow_ff '0xFFFFFFFFFFFFFFFFF\n' "$M_OVF" 1
ok int_bin '0b0 0b1 0b101 0b1111_1111\n' <<'EOF'
INT 1 0
INT 1 1
INT 1 5
INT 1 255
EOF 2
EOF
B64=$(printf '%64s' '' | tr ' ' 1)
ok int_bin_sixty_four_ones "0b$B64\\n" <<'EOF'
INT 1 18446744073709551615
EOF 2
EOF
ok int_bin_two_pow_sixty_three "0b1$(printf '%63s' '' | tr ' ' 0)\\n" <<'EOF'
INT 1 9223372036854775808
EOF 2
EOF
bad int_bin_two_pow_sixty_four_rejected "0b1$(printf '%64s' '' | tr ' ' 0)\\n" "$M_OVF" 1
ok int_underscores_dec '1_000_000 1_2_3 0_1\n' <<'EOF'
INT 1 1000000
INT 1 123
INT 1 1
EOF 2
EOF
ok int_adjacent_ops '5-3 3.14 -5\n' <<'EOF'
INT 1 5
OP_MINUS 1
INT 1 3
INT 1 3
OP_DOT 1
INT 1 14
OP_MINUS 1
INT 1 5
EOF 2
EOF
bad int_hex_empty '0x\n' "$M_NUM" 1
bad int_bin_empty '0b\n' "$M_NUM" 1
bad int_hex_empty_eof '0x' "$M_NUM" 1
bad int_hex_leading_underscore '0x_1\n' "$M_NUM" 1
bad int_bin_leading_underscore '0b_1\n' "$M_NUM" 1
bad int_trailing_underscore '1_\n' "$M_NUM" 1
bad int_trailing_underscore_hex '0x1_\n' "$M_NUM" 1
bad int_double_underscore '1__0\n' "$M_NUM" 1
bad int_underscore_then_letter '1_a\n' "$M_NUM" 1
bad int_bin_digit_two '0b2\n' "$M_NUM" 1
bad int_bin_digit_twelve '0b12\n' "$M_NUM" 1
bad int_letters_after_digits '12ab\n' "$M_NUM" 1
bad int_hex_bad_digit '0xZ\n' "$M_NUM" 1
bad int_hex_then_g '0xfg\n' "$M_NUM" 1
bad int_exponent '1e5\n' "$M_NUM" 1
bad int_uppercase_x '0X1\n' "$M_NUM" 1
bad int_uppercase_b '0B1\n' "$M_NUM" 1
bad int_malformed_line_two 'a\n0b3\n' "$M_NUM" 2
bad int_digit_then_ident_underscore '7_x\n' "$M_NUM" 1

# ---- string literals ----------------------------------------------------------------------------------
ok str_empty '""\n' <<'EOF'
STR 1 0 ""
EOF 2
EOF
ok str_simple '"hello"\n' <<'EOF'
STR 1 5 "hello"
EOF 2
EOF
ok str_escape_n '"a\\nb"\n' <<'EOF'
STR 1 3 "a\nb"
EOF 2
EOF
ok str_escape_t '"\\t"\n' <<'EOF'
STR 1 1 "\t"
EOF 2
EOF
ok str_escape_r '"\\r"\n' <<'EOF'
STR 1 1 "\r"
EOF 2
EOF
ok str_escape_backslash '"\\\\"\n' <<'EOF'
STR 1 1 "\\"
EOF 2
EOF
ok str_escape_quote '"\\""\n' <<'EOF'
STR 1 1 "\""
EOF 2
EOF
ok str_escape_nul '"\\0"\n' <<'EOF'
STR 1 1 "\0"
EOF 2
EOF
ok str_escape_hex '"\\x41\\x7a\\xFF\\x00\\x0a"\n' <<'EOF'
STR 1 5 "Az\xFF\0\n"
EOF 2
EOF
ok str_escape_hex_mixed_case '"\\xaB\\xCd"\n' <<'EOF'
STR 1 2 "\xAB\xCD"
EOF 2
EOF
ok str_all_escapes '"\\n\\t\\r\\\\\\"\\0\\x41"\n' <<'EOF'
STR 1 7 "\n\t\r\\\"\0A"
EOF 2
EOF
ok str_nul_then_digit '"\\0" "\\x00" "\\0\\x30"\n' <<'EOF'
STR 1 1 "\0"
STR 1 1 "\0"
STR 1 2 "\00"
EOF 2
EOF
ok str_utf_eight_inside '"\303\251"\n' <<'EOF'
STR 1 2 "\xC3\xA9"
EOF 2
EOF
ok str_raw_tab 'x "a\tb"\n' <<'EOF'
IDENT 1 @H:x x
STR 1 3 "a\tb"
EOF 2
EOF
ok str_control_bytes '"\001\177"\n' <<'EOF'
STR 1 2 "\x01\x7F"
EOF 2
EOF
ok str_comment_markers_inside '"#/?x?/ // <-"\n' <<'EOF'
STR 1 12 "#/?x?/ // <-"
EOF 2
EOF
ok str_adjacent '"a""b"\n' <<'EOF'
STR 1 1 "a"
STR 1 1 "b"
EOF 2
EOF
ok str_then_ident '"a"b\n' <<'EOF'
STR 1 1 "a"
IDENT 1 @H:b b
EOF 2
EOF
ok str_lines '"a"\n\n"bc"\n' <<'EOF'
STR 1 1 "a"
STR 3 2 "bc"
EOF 4
EOF
X1000=$(printf '%1000s' '' | tr ' ' x)
ok str_long_one_thousand "\"$X1000\"\\n" <<EOF
STR 1 1000 "$X1000"
EOF 2
EOF
ok str_space_and_symbols '"  +-*/%%&|^~!<>=(){}[],;:."\n' <<'EOF'
STR 1 25 "  +-*/%&|^~!<>=(){}[],;:."
EOF 2
EOF
bad str_unterminated_eof '"abc' "$M_STRU" 1
bad str_unterminated_line_three 'x\ny\n"abc' "$M_STRU" 3
bad str_newline_inside '"abc\nx"\n' "$M_STNL" 1
bad str_newline_inside_line_two '\n"abc\n' "$M_STNL" 2
bad str_cr_inside '"ab\015cd"\n' "$M_STNL" 1
bad str_escape_q '"\\q"\n' "$M_ESC" 1
bad str_escape_digit '"\\1"\n' "$M_ESC" 1
bad str_escape_upper_n '"\\N"\n' "$M_ESC" 1
bad str_escape_upper_x '"\\X41"\n' "$M_ESC" 1
bad str_escape_hex_short '"\\x4"\n' "$M_ESC" 1
bad str_escape_hex_bad '"\\xG0"\n' "$M_ESC" 1
bad str_escape_hex_bad_two '"\\x0G"\n' "$M_ESC" 1
bad str_escape_hex_eof '"\\x' "$M_ESC" 1
bad str_escape_hex_one_digit_eof '"\\x4' "$M_ESC" 1
bad str_backslash_eof '"\\' "$M_STRU" 1
bad str_backslash_newline '"a\\\nb"\n' "$M_ESC" 1
bad str_escape_line_four 'a\nb\nc\n"\\z"\n' "$M_ESC" 4
bad str_raw_nul '"a\000b"\n' "$M_NUL" 1
bad str_escape_space '"\\ "\n' "$M_ESC" 1

# ---- identifiers, $words, dunders ---------------------------------------------------------------------
ok id_simple 'foo bar_1 _x X9 a1b2c3\n' <<'EOF'
IDENT 1 @H:foo foo
IDENT 1 @H:bar_1 bar_1
IDENT 1 @H:_x _x
IDENT 1 @H:X9 X9
IDENT 1 @H:a1b2c3 a1b2c3
EOF 2
EOF
ok id_underscore_forms '_ __ ___ ____ _____ ___x__ __x x__ _x_ __x_\n' <<'EOF'
IDENT 1 @H:_ _
IDENT 1 @H:__ __
IDENT 1 @H:___ ___
IDENT 1 @H:____ ____
IDENT 1 @H:_____ _____
IDENT 1 @H:___x__ ___x__
IDENT 1 @H:__x __x
IDENT 1 @H:x__ x__
IDENT 1 @H:_x_ _x_
IDENT 1 @H:__x_ __x_
EOF 2
EOF
ok id_keyword_like 'fn struct int64 uint8 bool ptr void True False TRUE trueish true1 ret\n' <<'EOF'
IDENT 1 @H:fn fn
IDENT 1 @H:struct struct
IDENT 1 @H:int64 int64
IDENT 1 @H:uint8 uint8
IDENT 1 @H:bool bool
IDENT 1 @H:ptr ptr
IDENT 1 @H:void void
IDENT 1 @H:True True
IDENT 1 @H:False False
IDENT 1 @H:TRUE TRUE
IDENT 1 @H:trueish trueish
IDENT 1 @H:true1 true1
IDENT 1 @H:ret ret
EOF 2
EOF
N60=$(printf '%60s' '' | tr ' ' a)
N61=$(printf '%61s' '' | tr ' ' a)
ok id_len_sixty_ok "$N60\\n" <<EOF
IDENT 1 @H:$N60 $N60
EOF 2
EOF
bad id_len_sixty_one_rejected "$N61\\n" "$M_IDL" 1
bad id_len_sixty_one_line_two "x\\n$N61\\n" "$M_IDL" 2
ok id_len_sixty_underscores "$(printf '%60s' '' | tr ' ' _)\\n" <<EOF
IDENT 1 @H:$(printf '%60s' '' | tr ' ' _) $(printf '%60s' '' | tr ' ' _)
EOF 2
EOF
bad id_dollar_len_sixty_one_rejected "\$$N61\\n" "$M_IDL" 1
bad id_dollar_len_sixty_unknown "\$$N60\\n" "$M_KW" 1
bad id_dunder_x '__x__\n' "$M_DUN" 1
bad id_dunder_init '__init__\n' "$M_DUN" 1
bad id_dunder_main_line_three 'a\nb\n  __main__\n' "$M_DUN" 3
bad id_dunder_digits '__a1__\n' "$M_DUN" 1
bad id_dunder_upper '__X__\n' "$M_DUN" 1
bad id_dunder_minimal_with_underscore_inside '__a_b__\n' "$M_DUN" 1
bad id_dunder_after_statement '$ret __x__;\n' "$M_DUN" 1
ok id_not_dunder_trailing 'abc__ __abc __x__y\n' <<'EOF'
IDENT 1 @H:abc__ abc__
IDENT 1 @H:__abc __abc
IDENT 1 @H:__x__y __x__y
EOF 2
EOF
bad id_nonascii_alone '\303\251\n' "$M_HI" 1
bad id_nonascii_after_ident 'a\303\251\n' "$M_HI" 1
bad kw_dollar_alone '$\n' "$M_KW" 1
bad kw_dollar_eof '$' "$M_KW" 1
bad kw_dollar_space '$ fn\n' "$M_KW" 1
bad kw_unknown_word '$foo\n' "$M_KW" 1
bad kw_digit_after_dollar '$1\n' "$M_KW" 1
bad kw_prefix_of_keyword '$fn_\n' "$M_KW" 1
bad kw_uppercase '$FN\n' "$M_KW" 1
bad kw_double_dollar '$$\n' "$M_KW" 1
bad kw_dollar_after_keyword '$fn$\n' "$M_KW" 1
bad kw_underscore_word '$_x\n' "$M_KW" 1
bad kw_sys_unknown '$sys_exit2\n' "$M_KW" 1
bad kw_sys_prefix '$sys\n' "$M_KW" 1
bad kw_true_with_dollar '$true\n' "$M_KW" 1
bad kw_unknown_line_three 'a\nb\n$nope\n' "$M_KW" 3
bad kw_dollar_then_paren '$(x)\n' "$M_KW" 1
ok kw_adjacent_punct '$fn.x $ret;$struct:P{$buf[uint8:16]b;\n' <<'EOF'
KW_FN 1
OP_DOT 1
IDENT 1 @H:x x
KW_RET 1
OP_SEMI 1
KW_STRUCT 1
OP_COLON 1
IDENT 1 @H:P P
OP_LBRACE 1
KW_BUF 1
OP_LBRACK 1
IDENT 1 @H:uint8 uint8
OP_COLON 1
INT 1 16
OP_RBRACK 1
IDENT 1 @H:b b
OP_SEMI 1
EOF 2
EOF

# ---- comments, whitespace, empty files ----------------------------------------------------------------
ok empty_file '' <<'EOF'
EOF 1
EOF
ok only_newline '\n' <<'EOF'
EOF 2
EOF
ok only_blank_lines_spaces_tabs ' \t\n\t \n\n' <<'EOF'
EOF 4
EOF
ok only_hash_comment '# hello\n' <<'EOF'
EOF 2
EOF
ok only_hash_comments_many '# a\n# b\n\n# c\n' <<'EOF'
EOF 5
EOF
ok only_block_comment '/? hello ?/\n' <<'EOF'
EOF 2
EOF
ok only_comments_mixed '# one\n/? two\nthree ?/ # four\n/? five ?/\n' <<'EOF'
EOF 5
EOF
ok hash_comment_eof_no_newline '# hello' <<'EOF'
EOF 1
EOF
ok hash_comment_after_token_eof 'a # b' <<'EOF'
IDENT 1 @H:a a
EOF 1
EOF
ok hash_comment_empty '#\nx\n' <<'EOF'
IDENT 2 @H:x x
EOF 3
EOF
ok hash_comment_then_token '# c\nx\n' <<'EOF'
IDENT 2 @H:x x
EOF 3
EOF
ok hash_comment_mid_line 'a # b c\nd\n' <<'EOF'
IDENT 1 @H:a a
IDENT 2 @H:d d
EOF 3
EOF
ok hash_comment_hides_everything '# $fn "unterminated /? ?/ @ \\ 0x\nx\n' <<'EOF'
IDENT 2 @H:x x
EOF 3
EOF
ok hash_hides_block_open '# /? \nx\n' <<'EOF'
IDENT 2 @H:x x
EOF 3
EOF
ok block_simple '/? c ?/ x\n' <<'EOF'
IDENT 1 @H:x x
EOF 2
EOF
ok block_multiline '/? l1\nl2\nl3 ?/ x\n' <<'EOF'
IDENT 3 @H:x x
EOF 4
EOF
ok block_adjacent_tokens 'a/?x?/b\n' <<'EOF'
IDENT 1 @H:a a
IDENT 1 @H:b b
EOF 2
EOF
ok block_empty '/??/ x\n' <<'EOF'
IDENT 1 @H:x x
EOF 2
EOF
ok block_no_nesting '/? /? ?/ x\n' <<'EOF'
IDENT 1 @H:x x
EOF 2
EOF
ok block_hides_hash_and_quote '/? # " ?/ x\n' <<'EOF'
IDENT 1 @H:x x
EOF 2
EOF
ok block_hides_newline_hash '/? a\n# b ?/ x\n' <<'EOF'
IDENT 2 @H:x x
EOF 3
EOF
ok block_line_numbers 'a /? \n\n ?/ b\nc\n' <<'EOF'
IDENT 1 @H:a a
IDENT 3 @H:b b
IDENT 4 @H:c c
EOF 5
EOF
ok block_then_eof_no_newline '/? x ?/' <<'EOF'
EOF 1
EOF
ok block_with_slashes '/? // / ? /? ?/ y\n' <<'EOF'
IDENT 1 @H:y y
EOF 2
EOF
ok block_high_bytes '/? \303\251 \377 ?/ x\n' <<'EOF'
IDENT 1 @H:x x
EOF 2
EOF
ok hash_high_bytes '# \303\251 \377\nx\n' <<'EOF'
IDENT 2 @H:x x
EOF 3
EOF
ok hash_then_block_close_stray '# /? \nx\n' <<'EOF'
IDENT 2 @H:x x
EOF 3
EOF
bad block_nested_leaves_close '/? /? ?/ x ?/\n' "$M_CHR" 1
bad block_unterminated '/? abc\n' "$M_BCOM" 1
bad block_unterminated_line_three '\n\n/? a\nb\n' "$M_BCOM" 3
bad block_open_eof '/?' "$M_BCOM" 1
bad block_opener_closer_overlap '/?/\n' "$M_BCOM" 1
bad block_trailing_qmark '/? a ?' "$M_BCOM" 1
bad block_trailing_qmark_newline '/? a ?\n' "$M_BCOM" 1
bad block_after_code_unterminated 'x y\nz /? q\n' "$M_BCOM" 2
bad comment_nul_in_hash '# a\000b\nx\n' "$M_NUL" 1
bad comment_nul_in_block '/? a\nb\000 ?/\n' "$M_NUL" 2
ok ws_tabs '\ta\t\tb\t\n' <<'EOF'
IDENT 1 @H:a a
IDENT 1 @H:b b
EOF 2
EOF
ok ws_cr_alone_is_space 'a\rb\n' <<'EOF'
IDENT 1 @H:a a
IDENT 1 @H:b b
EOF 2
EOF
ok ws_many_spaces '   a      b   \n' <<'EOF'
IDENT 1 @H:a a
IDENT 1 @H:b b
EOF 2
EOF

# ---- CRLF == LF (pairs have identical goldens) ---------------------------------------------------------
ok crlf_lf_simple_lf 'a\nb\n' <<'EOF'
IDENT 1 @H:a a
IDENT 2 @H:b b
EOF 3
EOF
ok crlf_lf_simple_crlf 'a\r\nb\r\n' <<'EOF'
IDENT 1 @H:a a
IDENT 2 @H:b b
EOF 3
EOF
ok crlf_lf_comments_lf '# c\n/? x\ny ?/ z\n' <<'EOF'
IDENT 3 @H:z z
EOF 4
EOF
ok crlf_lf_comments_crlf '# c\r\n/? x\r\ny ?/ z\r\n' <<'EOF'
IDENT 3 @H:z z
EOF 4
EOF
ok crlf_lf_blank_lf '\n\nx\n' <<'EOF'
IDENT 3 @H:x x
EOF 4
EOF
ok crlf_lf_blank_crlf '\r\n\r\nx\r\n' <<'EOF'
IDENT 3 @H:x x
EOF 4
EOF
ok crlf_no_final_newline 'a\r\nb' <<'EOF'
IDENT 1 @H:a a
IDENT 2 @H:b b
EOF 2
EOF
ok crlf_string_after '"a"\r\n"b"\r\n' <<'EOF'
STR 1 1 "a"
STR 2 1 "b"
EOF 3
EOF
ok crlf_hash_comment_eof '# c\r' <<'EOF'
EOF 1
EOF
bad crlf_error_line '\r\na\r\n@\r\n' "$M_CHR" 3
bad lf_error_line '\na\n@\n' "$M_CHR" 3

# ---- control / non-ASCII / NUL bytes ---------------------------------------------------------------------
bad byte_formfeed 'a\014b\n' "$M_CHR" 1
bad byte_vtab 'a\013b\n' "$M_CHR" 1
bad byte_ctrl_zero_one '\001\n' "$M_CHR" 1
bad byte_ctrl_one_f '\037\n' "$M_CHR" 1
bad byte_del '\177\n' "$M_CHR" 1
bad byte_nul_in_code 'a\000b\n' "$M_NUL" 1
bad byte_nul_first '\000' "$M_NUL" 1
bad byte_nul_eof_line_three 'a\nb\nc \000' "$M_NUL" 3
bad byte_high_eighty '\200\n' "$M_HI" 1
bad byte_high_ff 'x \377\n' "$M_HI" 1
bad byte_high_after_string '"a" \303\251\n' "$M_HI" 1
bad byte_utf_eight_bom '\357\273\277x\n' "$M_HI" 1
bad byte_utf_eight_after_comment '# c\n\342\202\254\n' "$M_HI" 2
ok byte_high_only_in_string_and_comment '"\342\202\254" # \303\251\n/? \377 ?/ x\n' <<'EOF'
STR 1 3 "\xE2\x82\xAC"
IDENT 2 @H:x x
EOF 3
EOF
bad err_line_after_comments '# a\n/? b\nc ?/\n\n@\n' "$M_CHR" 5
bad err_line_after_tabs '\t\t@\n' "$M_CHR" 1
bad err_line_after_strings '"a"\n"b"\n\n@' "$M_CHR" 4
bad err_line_after_cr_only 'a\rb\r@' "$M_CHR" 1

# ---- line numbers --------------------------------------------------------------------------------------
ok lines_blank_lines '\n\n\nx\n\n' <<'EOF'
IDENT 4 @H:x x
EOF 6
EOF
ok lines_eof_no_newline 'x\ny' <<'EOF'
IDENT 1 @H:x x
IDENT 2 @H:y y
EOF 2
EOF
ok lines_each_token 'a\nb\nc\n' <<'EOF'
IDENT 1 @H:a a
IDENT 2 @H:b b
IDENT 3 @H:c c
EOF 4
EOF
ok lines_comment_and_block_between 'a\n# c\n/? q\nr ?/\nb\n' <<'EOF'
IDENT 1 @H:a a
IDENT 5 @H:b b
EOF 6
EOF

# ---- --eol-semicolons ------------------------------------------------------------------------------------
EOLF=--eol-semicolons
ok eol_basic '$var: int64 a <- 1\n$var: int64 b <- 2\n' $EOLF <<'EOF'
KW_VAR 1
OP_COLON 1
IDENT 1 @H:int64 int64
IDENT 1 @H:a a
OP_ASSIGN 1
INT 1 1
OP_SEMI 1
KW_VAR 2
OP_COLON 2
IDENT 2 @H:int64 int64
IDENT 2 @H:b b
OP_ASSIGN 2
INT 2 2
OP_SEMI 2
EOF 3
EOF
ok eol_continuation_plus 'x <- 1 +\n2\n' $EOLF <<'EOF'
IDENT 1 @H:x x
OP_ASSIGN 1
INT 1 1
OP_PLUS 1
INT 2 2
OP_SEMI 2
EOF 3
EOF
ok eol_continuation_set 'a +\nb -\nc *\nd &&\ne ||\nf <-\ng ->\nh ,\ni .\nj\n' $EOLF <<'EOF'
IDENT 1 @H:a a
OP_PLUS 1
IDENT 2 @H:b b
OP_MINUS 2
IDENT 3 @H:c c
OP_STAR 3
IDENT 4 @H:d d
OP_ANDAND 4
IDENT 5 @H:e e
OP_OROR 5
IDENT 6 @H:f f
OP_ASSIGN 6
IDENT 7 @H:g g
OP_ARROW 7
IDENT 8 @H:h h
OP_COMMA 8
IDENT 9 @H:i i
OP_DOT 9
IDENT 10 @H:j j
OP_SEMI 10
EOF 11
EOF
ok eol_noncontinuation_eq_floordiv 'a ==\nb //\nc\n' $EOLF <<'EOF'
IDENT 1 @H:a a
OP_EQ 1
OP_SEMI 1
IDENT 2 @H:b b
OP_FLOORDIV 2
OP_SEMI 2
IDENT 3 @H:c c
OP_SEMI 3
EOF 4
EOF
ok eol_parens_span 'f(a,\nb)\n' $EOLF <<'EOF'
IDENT 1 @H:f f
OP_LPAREN 1
IDENT 1 @H:a a
OP_COMMA 1
IDENT 2 @H:b b
OP_RPAREN 2
OP_SEMI 2
EOF 3
EOF
ok eol_brackets_span 'a[\n1]\n' $EOLF <<'EOF'
IDENT 1 @H:a a
OP_LBRACK 1
INT 2 1
OP_RBRACK 2
OP_SEMI 2
EOF 3
EOF
ok eol_braces_body '$fn f() {\n$ret 1\n}\n' $EOLF <<'EOF'
KW_FN 1
IDENT 1 @H:f f
OP_LPAREN 1
OP_RPAREN 1
OP_LBRACE 1
KW_RET 2
INT 2 1
OP_SEMI 2
OP_RBRACE 3
EOF 4
EOF
ok eol_explicit_semis_not_doubled 'a;\nb;\n' $EOLF <<'EOF'
IDENT 1 @H:a a
OP_SEMI 1
IDENT 2 @H:b b
OP_SEMI 2
EOF 3
EOF
ok eol_blank_and_comments 'a # c\n\n# only\nb /? x ?/\n' $EOLF <<'EOF'
IDENT 1 @H:a a
OP_SEMI 1
IDENT 4 @H:b b
OP_SEMI 4
EOF 5
EOF
ok eol_block_comment_with_newline 'a /? x\ny ?/ b\n' $EOLF <<'EOF'
IDENT 1 @H:a a
OP_SEMI 1
IDENT 2 @H:b b
OP_SEMI 2
EOF 3
EOF
ok eol_eof_without_newline 'a\nb' $EOLF <<'EOF'
IDENT 1 @H:a a
OP_SEMI 1
IDENT 2 @H:b b
OP_SEMI 2
EOF 2
EOF
ok eol_eof_after_operator 'a +' $EOLF <<'EOF'
IDENT 1 @H:a a
OP_PLUS 1
EOF 1
EOF
ok eol_two_statements_one_line 'a; b\n' $EOLF <<'EOF'
IDENT 1 @H:a a
OP_SEMI 1
IDENT 1 @H:b b
OP_SEMI 1
EOF 2
EOF
ok eol_string_and_ret_bare '"s"\n$ret\n' $EOLF <<'EOF'
STR 1 1 "s"
OP_SEMI 1
KW_RET 2
OP_SEMI 2
EOF 3
EOF
ok eol_break_continue '$break\n$continue\n' $EOLF <<'EOF'
KW_BREAK 1
OP_SEMI 1
KW_CONTINUE 2
OP_SEMI 2
EOF 3
EOF
ok eol_unmatched_close_paren ')\n' $EOLF <<'EOF'
OP_RPAREN 1
OP_SEMI 1
EOF 2
EOF
ok eol_depth_across_comments 'f(\n# c\n/? x\ny ?/\n)\n' $EOLF <<'EOF'
IDENT 1 @H:f f
OP_LPAREN 1
OP_RPAREN 5
OP_SEMI 5
EOF 6
EOF
ok eol_crlf 'a\r\nb\r\n' $EOLF <<'EOF'
IDENT 1 @H:a a
OP_SEMI 1
IDENT 2 @H:b b
OP_SEMI 2
EOF 3
EOF
ok eol_empty_file '' $EOLF <<'EOF'
EOF 1
EOF
ok eol_only_comments '# a\n/? b ?/\n' $EOLF <<'EOF'
EOF 3
EOF
ok eol_off_by_default 'a\nb\n' <<'EOF'
IDENT 1 @H:a a
IDENT 2 @H:b b
EOF 3
EOF
bad eol_error_still_reported 'a\n@\n' "$M_CHR" 2 $EOLF

# ---- whole programs -------------------------------------------------------------------------------------
ok prog_hello '$fn:"main"() -> int64 {\n    $sys_write(1, "hi\\n", 3);\n    $ret 0;\n}\n' <<'EOF'
KW_FN 1
OP_COLON 1
STR 1 4 "main"
OP_LPAREN 1
OP_RPAREN 1
OP_ARROW 1
IDENT 1 @H:int64 int64
OP_LBRACE 1
KW_SYS_WRITE 2
OP_LPAREN 2
INT 2 1
OP_COMMA 2
STR 2 3 "hi\n"
OP_COMMA 2
INT 2 3
OP_RPAREN 2
OP_SEMI 2
KW_RET 3
INT 3 0
OP_SEMI 3
OP_RBRACE 4
EOF 5
EOF
ok prog_struct_buf '$struct:Point { int64 x; int64 y; }\n$buf[uint8:64] scratch;\n$fn:"add"(int64 a, int64 b) -> int64 {\n    $ret a + b;\n}\n' <<'EOF'
KW_STRUCT 1
OP_COLON 1
IDENT 1 @H:Point Point
OP_LBRACE 1
IDENT 1 @H:int64 int64
IDENT 1 @H:x x
OP_SEMI 1
IDENT 1 @H:int64 int64
IDENT 1 @H:y y
OP_SEMI 1
OP_RBRACE 1
KW_BUF 2
OP_LBRACK 2
IDENT 2 @H:uint8 uint8
OP_COLON 2
INT 2 64
OP_RBRACK 2
IDENT 2 @H:scratch scratch
OP_SEMI 2
KW_FN 3
OP_COLON 3
STR 3 3 "add"
OP_LPAREN 3
IDENT 3 @H:int64 int64
IDENT 3 @H:a a
OP_COMMA 3
IDENT 3 @H:int64 int64
IDENT 3 @H:b b
OP_RPAREN 3
OP_ARROW 3
IDENT 3 @H:int64 int64
OP_LBRACE 3
KW_RET 4
IDENT 4 @H:a a
OP_PLUS 4
IDENT 4 @H:b b
OP_SEMI 4
OP_RBRACE 5
EOF 6
EOF
ok prog_control_flow '$while (i < n && !(i == 3)) {\n  $if (i %% 2 == 0) { i <- i + 1; $continue; } $else $if (i >= 7) { $break; }\n  i <- i <&s 1 | 0x10 ^ ~i;\n}\n' <<'EOF'
KW_WHILE 1
OP_LPAREN 1
IDENT 1 @H:i i
OP_LT 1
IDENT 1 @H:n n
OP_ANDAND 1
OP_BANG 1
OP_LPAREN 1
IDENT 1 @H:i i
OP_EQ 1
INT 1 3
OP_RPAREN 1
OP_RPAREN 1
OP_LBRACE 1
KW_IF 2
OP_LPAREN 2
IDENT 2 @H:i i
OP_PERCENT 2
INT 2 2
OP_EQ 2
INT 2 0
OP_RPAREN 2
OP_LBRACE 2
IDENT 2 @H:i i
OP_ASSIGN 2
IDENT 2 @H:i i
OP_PLUS 2
INT 2 1
OP_SEMI 2
KW_CONTINUE 2
OP_SEMI 2
OP_RBRACE 2
KW_ELSE 2
KW_IF 2
OP_LPAREN 2
IDENT 2 @H:i i
OP_GE 2
INT 2 7
OP_RPAREN 2
OP_LBRACE 2
KW_BREAK 2
OP_SEMI 2
OP_RBRACE 2
IDENT 3 @H:i i
OP_ASSIGN 3
IDENT 3 @H:i i
OP_SHL 3
INT 3 1
OP_PIPE 3
INT 3 16
OP_CARET 3
OP_TILDE 3
IDENT 3 @H:i i
OP_SEMI 3
OP_RBRACE 4
EOF 5
EOF
ok prog_crlf_with_comments '# header\r\n$fn:"f"() { /? note ?/\r\n  $ret 0xFF_00; # tail\r\n}\r\n' <<'EOF'
KW_FN 2
OP_COLON 2
STR 2 1 "f"
OP_LPAREN 2
OP_RPAREN 2
OP_LBRACE 2
KW_RET 3
INT 3 65280
OP_SEMI 3
OP_RBRACE 4
EOF 5
EOF
ok prog_all_keywords_line '$struct $fn $var $buf $if $else $while $break $continue $ret $sys_open $sys_read $sys_write $sys_close $sys_mmap $sys_exit true false\n' <<'EOF'
KW_STRUCT 1
KW_FN 1
KW_VAR 1
KW_BUF 1
KW_IF 1
KW_ELSE 1
KW_WHILE 1
KW_BREAK 1
KW_CONTINUE 1
KW_RET 1
KW_SYS_OPEN 1
KW_SYS_READ 1
KW_SYS_WRITE 1
KW_SYS_CLOSE 1
KW_SYS_MMAP 1
KW_SYS_EXIT 1
KW_TRUE 1
KW_FALSE 1
EOF 2
EOF
ok prog_all_operators_line '<&s >&s <= >= == != && || <- -> // + - * %% & | ^ ~ < > ! ( ) { } [ ] , ; : .\n' <<'EOF'
OP_SHL 1
OP_SHR 1
OP_LE 1
OP_GE 1
OP_EQ 1
OP_NE 1
OP_ANDAND 1
OP_OROR 1
OP_ASSIGN 1
OP_ARROW 1
OP_FLOORDIV 1
OP_PLUS 1
OP_MINUS 1
OP_STAR 1
OP_PERCENT 1
OP_AMP 1
OP_PIPE 1
OP_CARET 1
OP_TILDE 1
OP_LT 1
OP_GT 1
OP_BANG 1
OP_LPAREN 1
OP_RPAREN 1
OP_LBRACE 1
OP_RBRACE 1
OP_LBRACK 1
OP_RBRACK 1
OP_COMMA 1
OP_SEMI 1
OP_COLON 1
OP_DOT 1
EOF 2
EOF
ok prog_fnv_style 'h <- (h ^ c) * 0x100_0000_01B3;\nh <- h <&s 13 | h >&s 51;\n' <<'EOF'
IDENT 1 @H:h h
OP_ASSIGN 1
OP_LPAREN 1
IDENT 1 @H:h h
OP_CARET 1
IDENT 1 @H:c c
OP_RPAREN 1
OP_STAR 1
INT 1 1099511628211
OP_SEMI 1
IDENT 2 @H:h h
OP_ASSIGN 2
IDENT 2 @H:h h
OP_SHL 2
INT 2 13
OP_PIPE 2
IDENT 2 @H:h h
OP_SHR 2
INT 2 51
OP_SEMI 2
EOF 3
EOF
