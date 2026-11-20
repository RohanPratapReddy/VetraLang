#!/bin/sh
# diag/gen.sh : regenerates the diagnostic fixtures (<name>.vtra) and the expectation table diag.tbl in this directory.
# Table columns:  <name> <TAG> <line>     (line: N exact, "N-M" range for end-of-input errors, "*" = not checked)
# A line that carries the marker comment "#@ERR" is the expected error line (computed here, so hand-counting cannot
# drift); cases whose offending text cannot carry a comment (strings, block comments, raw bytes) use an explicit number.
# POSIX sh + awk + printf.
HERE=$(cd "$(dirname "$0")" && pwd)
cd "$HERE" || exit 1
rm -f ./*.vtra diag.tbl
: > diag.tbl
H='$fn:"main"(int64 argc, ptr argv) -> int64 {'
# d <name> <TAG>            program on stdin, line from the #@ERR marker
d() {
    cat > "$1.vtra"
    ln=$(awk '/#@ERR/{ print NR; exit }' "$1.vtra")
    [ -n "$ln" ] || { echo "gen.sh: no #@ERR marker in $1" >&2; exit 1; }
    echo "$1 $2 $ln" >> diag.tbl
}
# dl <name> <TAG> <line>    program on stdin, explicit line spec
dl() { cat > "$1.vtra"; echo "$1 $2 $3" >> diag.tbl; }
# dp <name> <TAG> <line> <printf-format> [args] : raw bytes via printf
dp() { n=$1; t=$2; l=$3; shift 3; printf "$@" > "$n.vtra"; echo "$n $t $l" >> diag.tbl; }

E=ERR_BOOT_001

# ------------------------------------------------------------------ grammar: statements
d g_missing_semi_ret $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret 0 }   #@ERR
EOF
d g_missing_semi_var $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 x <- 1 $ret x; }   #@ERR
EOF
d g_missing_semi_assign $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 x <- 1;
    x <- 2 x <- 3;   #@ERR
    $ret x;
}
EOF
d g_missing_semi_expr $E <<'EOF'
$fn:"f"() -> int64 { $ret 1; }
$fn:"main"(int64 argc, ptr argv) -> int64 {
    f() f();   #@ERR
    $ret 0;
}
EOF
d g_missing_arrow_var $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 x 1;   #@ERR
    $ret x;
}
EOF
d g_var_no_init $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 x;   #@ERR
    $ret 0;
}
EOF
d g_var_no_colon $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var int64 x <- 1;   #@ERR
    $ret x;
}
EOF
d g_var_no_name $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 <- 1;   #@ERR
    $ret 0;
}
EOF
d g_var_no_type $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: x <- 1;   #@ERR
    $ret 0;
}
EOF
d g_var_unknown_type $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: Nosuch x <- 1;   #@ERR
    $ret 0;
}
EOF
d g_assign_eq $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 x <- 1;
    x = 2;   #@ERR
    $ret x;
}
EOF
d g_assign_to_literal $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    5 <- 1;   #@ERR
    $ret 0;
}
EOF
d g_assign_to_call $E <<'EOF'
$fn:"f"() -> int64 { $ret 1; }
$fn:"main"(int64 argc, ptr argv) -> int64 {
    f() <- 1;   #@ERR
    $ret 0;
}
EOF
d g_assign_to_paren $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 x <- 1;
    (x) <- 2;   #@ERR
    $ret x;
}
EOF
d g_assign_to_expr $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 x <- 1;
    x + 1 <- 2;   #@ERR
    $ret x;
}
EOF
d g_assign_to_function $E <<'EOF'
$fn:"f"() -> int64 { $ret 1; }
$fn:"main"(int64 argc, ptr argv) -> int64 {
    f <- 2;   #@ERR
    $ret 0;
}
EOF
d g_assign_to_buf $E <<'EOF'
$buf[uint8:8] b;
$fn:"main"(int64 argc, ptr argv) -> int64 {
    b <- 2;   #@ERR
    $ret 0;
}
EOF
d g_assign_to_string $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    "abc" <- 2;   #@ERR
    $ret 0;
}
EOF
d g_empty_rhs $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 x <- 0;
    x <- ;   #@ERR
    $ret x;
}
EOF
d g_stray_semicolon_expr $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret ;;   #@ERR
}
EOF
d g_stray_close_brace $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret 0;
}
}   #@ERR
EOF
d g_stray_close_paren $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret (1 + 2));   #@ERR
}
EOF
d g_unclosed_paren $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret (1 + 2;   #@ERR
}
EOF
d g_empty_parens_expr $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret ();   #@ERR
}
EOF
d g_operator_no_rhs $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret 1 + ;   #@ERR
}
EOF
d g_operator_no_lhs $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret * 2;   #@ERR
}
EOF
d g_double_binop $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret 1 + * 2;   #@ERR
}
EOF
d g_two_operands $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret 1 2;   #@ERR
}
EOF
d g_toplevel_stmt $E <<'EOF'
$ret 1;   #@ERR
EOF
d g_toplevel_assign $E <<'EOF'
x <- 1;   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d g_toplevel_number $E <<'EOF'
42   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d g_toplevel_var $E <<'EOF'
$var: int64 g <- 1;   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d g_toplevel_if $E <<'EOF'
$if (1) { }   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF

# ------------------------------------------------------------------ grammar: control flow
d g_if_no_parens $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $if 1 { $ret 1; }   #@ERR
    $ret 0;
}
EOF
d g_if_no_block $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $if (1) $ret 1;   #@ERR
    $ret 0;
}
EOF
d g_if_empty_cond $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $if () { $ret 1; }   #@ERR
    $ret 0;
}
EOF
d g_if_unclosed_cond $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $if (1 { $ret 1; }   #@ERR
    $ret 0;
}
EOF
d g_else_without_if $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $else { $ret 1; }   #@ERR
    $ret 0;
}
EOF
d g_else_junk $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $if (1) { $ret 1; } $else $ret 2;   #@ERR
    $ret 0;
}
EOF
d g_else_if_no_cond $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $if (1) { $ret 1; } $else $if { $ret 2; }   #@ERR
    $ret 0;
}
EOF
d g_while_no_parens $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $while 1 { $break; }   #@ERR
    $ret 0;
}
EOF
d g_while_no_block $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 x <- 0;
    $while (x < 3) x <- x + 1;   #@ERR
    $ret 0;
}
EOF
d g_break_outside_loop $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $break;   #@ERR
    $ret 0;
}
EOF
d g_continue_outside_loop $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $continue;   #@ERR
    $ret 0;
}
EOF
d g_break_in_if_only $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $if (1) { $break; }   #@ERR
    $ret 0;
}
EOF
d g_break_after_loop $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $while (0) { $break; }
    $break;   #@ERR
    $ret 0;
}
EOF
d g_break_in_next_fn $E <<'EOF'
$fn:"loopy"() -> int64 {
    $while (1) { $break; }
    $ret 0;
}
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $continue;   #@ERR
    $ret 0;
}
EOF
d g_break_no_semi $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $while (1) { $break }   #@ERR
    $ret 0;
}
EOF
d g_continue_no_semi $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $while (1) { $continue }   #@ERR
    $ret 0;
}
EOF
d g_break_with_value $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $while (1) { $break 1; }   #@ERR
    $ret 0;
}
EOF

# ------------------------------------------------------------------ grammar: $ret and function shape
d g_ret_void_with_value $E <<'EOF'
$fn:"f"() -> void { $ret 1; }   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d g_ret_nonvoid_bare $E <<'EOF'
$fn:"f"() -> int64 { $ret; }   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d g_nonvoid_no_final_ret $E <<'EOF'
$fn:"f"(int64 a) -> int64 {
    $var: int64 x <- a;
}   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d g_fn_no_name $E <<'EOF'
$fn main() -> int64 { $ret 0; }   #@ERR
EOF
d g_fn_name_not_string $E <<'EOF'
$fn:42() -> int64 { $ret 0; }   #@ERR
EOF
d g_fn_name_ident $E <<'EOF'
$fn:main() -> int64 { $ret 0; }   #@ERR
EOF
d g_fn_no_parens $E <<'EOF'
$fn:"main" -> int64 { $ret 0; }   #@ERR
EOF
d g_fn_unclosed_params $E <<'EOF'
$fn:"main"(int64 argc -> int64 { $ret 0; }   #@ERR
EOF
d g_fn_param_no_type $E <<'EOF'
$fn:"f"(a) -> int64 { $ret 0; }   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d g_fn_param_no_name $E <<'EOF'
$fn:"f"(int64) -> int64 { $ret 0; }   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d g_fn_param_trailing_comma $E <<'EOF'
$fn:"f"(int64 a,) -> int64 { $ret 0; }   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d g_fn_param_missing_comma $E <<'EOF'
$fn:"f"(int64 a int64 b) -> int64 { $ret 0; }   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d g_fn_param_unknown_type $E <<'EOF'
$fn:"f"(Nosuch a) -> int64 { $ret 0; }   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d g_fn_arrow_no_type $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> { $ret 0; }   #@ERR
EOF
d g_fn_ret_unknown_type $E <<'EOF'
$fn:"f"() -> Nosuch { $ret 0; }   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
dl g_fn_no_body $E 1-2 <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64
EOF
d g_fn_nested $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $fn:"inner"() -> int64 { $ret 1; }   #@ERR
    $ret 0;
}
EOF
d g_fn_seven_params $E <<'EOF'
$fn:"f"(int64 a, int64 b, int64 c, int64 d, int64 e, int64 g, int64 h) -> int64 { $ret a; }   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d g_call_seven_args $E <<'EOF'
$fn:"f"(int64 a, int64 b, int64 c, int64 d, int64 e, int64 g) -> int64 { $ret a; }
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret f(1, 2, 3, 4, 5, 6, 7);   #@ERR
}
EOF
d g_call_unclosed $E <<'EOF'
$fn:"f"(int64 a) -> int64 { $ret a; }
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret f(1;   #@ERR
}
EOF
d g_call_trailing_comma $E <<'EOF'
$fn:"f"(int64 a) -> int64 { $ret a; }
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret f(1,);   #@ERR
}
EOF
d g_call_leading_comma $E <<'EOF'
$fn:"f"(int64 a) -> int64 { $ret a; }
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret f(,1);   #@ERR
}
EOF

# ------------------------------------------------------------------ grammar: struct and buf declarations
d g_struct_no_name $E <<'EOF'
$struct: { int64 a; }   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d g_struct_no_brace $E <<'EOF'
$struct: S int64 a;   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d g_struct_field_no_semi $E <<'EOF'
$struct: S { int64 a int64 b; }   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d g_struct_field_no_type $E <<'EOF'
$struct: S { a; }   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d g_struct_field_unknown_type $E <<'EOF'
$struct: S { Nosuch a; }   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d g_struct_dup_field $E <<'EOF'
$struct: S { int64 a; int64 a; }   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d g_struct_unclosed $E <<'EOF'
$struct: S { int64 a;
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }   #@ERR
EOF
d g_struct_dup $E <<'EOF'
$struct: S { int64 a; }
$struct: S { int64 b; }   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d g_struct_unknown_field $E <<'EOF'
$struct: S { int64 a; }
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: S p <- $sys_mmap(4096);
    $ret p.nofield;   #@ERR
}
EOF
d g_struct_field_on_int $E <<'EOF'
$struct: S { int64 a; }
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 x <- 0;
    $ret x.a;   #@ERR
}
EOF
d g_struct_field_assign_unknown $E <<'EOF'
$struct: S { int64 a; }
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: S p <- $sys_mmap(4096);
    p.zzz <- 1;   #@ERR
    $ret 0;
}
EOF
d g_struct_dot_no_field $E <<'EOF'
$struct: S { int64 a; }
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: S p <- $sys_mmap(4096);
    $ret p.;   #@ERR
}
EOF
d g_struct_chained_dot $E <<'EOF'
$struct: S { int64 a; }
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: S p <- $sys_mmap(4096);
    $ret p.a.a;   #@ERR
}
EOF
d g_buf_elem_type $E <<'EOF'
$buf[int64:8] b;   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d g_buf_no_name $E <<'EOF'
$buf[uint8:8];   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d g_buf_no_semi $E <<'EOF'
$buf[uint8:8] b
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }   #@ERR
EOF
d g_buf_no_size $E <<'EOF'
$buf[uint8:] b;   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d g_buf_negative_size $E <<'EOF'
$buf[uint8:-1] b;   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d g_buf_no_bracket $E <<'EOF'
$buf uint8 8 b;   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d g_buf_unclosed $E <<'EOF'
$buf[uint8:8 b;   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d g_buf_local $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $buf[uint8:8] b;   #@ERR
    $ret 0;
}
EOF
d g_buf_size_expr $E <<'EOF'
$buf[uint8:2+2] b;   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d g_buf_dup $E <<'EOF'
$buf[uint8:8] b;
$buf[uint8:8] b;   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF

# ------------------------------------------------------------------ operators
d g_rel_chain_lt_lt $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret 1 < 2 < 3;   #@ERR
}
EOF
d g_rel_chain_vars $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 a <- 1;
    $var: int64 b <- 2;
    $var: int64 c <- 3;
    $ret a < b > c;   #@ERR
}
EOF
d g_rel_chain_le_ge $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret 1 <= 2 >= 0;   #@ERR
}
EOF
d g_rel_chain_in_if $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 x <- 5;
    $if (0 < x < 10) { $ret 1; }   #@ERR
    $ret 0;
}
EOF
d g_slash $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret 4 / 2;   #@ERR
}
EOF
d g_slash_assign $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 x <- 8;
    x <- x / 2;   #@ERR
    $ret x;
}
EOF
d g_shl_cpp $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret 1 << 3;   #@ERR
}
EOF
d g_shr_cpp $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret 16 >> 2;   #@ERR
}
EOF
d g_mod_assign_op $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 x <- 8;
    x += 2;   #@ERR
    $ret x;
}
EOF
d g_increment $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 x <- 8;
    x++;   #@ERR
    $ret x;
}
EOF
d g_ternary $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret 1 ? 2 : 3;   #@ERR
}
EOF
d g_assign_in_expr $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 x <- 1;
    $ret (x <- 2);   #@ERR
}
EOF
d g_bool_word_and $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret 1 and 0;   #@ERR
}
EOF
d g_pow_star_star $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret 2 ** 3;   #@ERR
}
EOF
d g_xor_caret_caret $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret 2 ^^ 3;   #@ERR
}
EOF
d g_member_call $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret 5.abs();   #@ERR
}
EOF

# ------------------------------------------------------------------ names, arity, redefinition
d n_unknown_var $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret nosuchvar;   #@ERR
}
EOF
d n_unknown_var_assign $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    nosuchvar <- 1;   #@ERR
    $ret 0;
}
EOF
d n_var_used_before_decl $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 y <- x + 1;   #@ERR
    $var: int64 x <- 1;
    $ret y;
}
EOF
d n_var_in_own_init $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 x <- x + 1;   #@ERR
    $ret x;
}
EOF
d n_local_of_other_fn $E <<'EOF'
$fn:"a"() -> int64 {
    $var: int64 secret <- 1;
    $ret secret;
}
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret secret;   #@ERR
}
EOF
d n_param_of_other_fn $E <<'EOF'
$fn:"a"(int64 pp) -> int64 { $ret pp; }
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret pp;   #@ERR
}
EOF
d n_call_var $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 x <- 1;
    $ret x(2);   #@ERR
}
EOF
d n_call_buf $E <<'EOF'
$buf[uint8:8] b;
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret b(2);   #@ERR
}
EOF
d n_fn_as_value $E <<'EOF'
$fn:"f"() -> int64 { $ret 1; }
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 x <- f;   #@ERR
    $ret x;
}
EOF
d n_arity_too_few $E <<'EOF'
$fn:"f"(int64 a, int64 b) -> int64 { $ret a + b; }
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret f(1);   #@ERR
}
EOF
d n_arity_too_many $E <<'EOF'
$fn:"f"(int64 a, int64 b) -> int64 { $ret a + b; }
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret f(1, 2, 3);   #@ERR
}
EOF
d n_arity_zero_given $E <<'EOF'
$fn:"f"(int64 a) -> int64 { $ret a; }
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret f();   #@ERR
}
EOF
dl n_arity_forward_call $E 2-4 <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret later(1, 2);   #@ERR
}
$fn:"later"(int64 a) -> int64 { $ret a; }
EOF
d n_arity_sys_write $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret $sys_write(1, "x");   #@ERR
}
EOF
d n_arity_sys_exit $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $sys_exit();   #@ERR
    $ret 0;
}
EOF
d n_arity_sys_open $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret $sys_open("x", 0);   #@ERR
}
EOF
d n_arity_sys_mmap $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret $sys_mmap(1, 2);   #@ERR
}
EOF
d n_arity_sys_close $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret $sys_close();   #@ERR
}
EOF
d n_arity_sys_read $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret $sys_read(0, "x", 1, 2);   #@ERR
}
EOF
d n_arity_load_u_eight $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret load_u8();   #@ERR
}
EOF
d n_arity_store_u_eight $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    store_u8(argv);   #@ERR
    $ret 0;
}
EOF
d n_arity_load_i_sixty_four $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret load_i64(argv, 1);   #@ERR
}
EOF
d n_arity_store_i_sixty_four $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    store_i64(argv, 1, 2);   #@ERR
    $ret 0;
}
EOF
d n_arity_addr_of $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret addr_of();   #@ERR
}
EOF
d n_addr_of_literal $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret addr_of(5);   #@ERR
}
EOF
d n_addr_of_expr $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 x <- 1;
    $ret addr_of(x + 1);   #@ERR
}
EOF
d n_addr_of_unknown $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret addr_of(nosuch);   #@ERR
}
EOF
d n_intrinsic_assign $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $sys_exit <- 1;   #@ERR
    $ret 0;
}
EOF
d n_intrinsic_no_call $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 x <- $sys_exit;   #@ERR
    $ret x;
}
EOF
d r_dup_fn $E <<'EOF'
$fn:"f"() -> int64 { $ret 1; }
$fn:"f"() -> int64 { $ret 2; }   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d r_dup_fn_diff_sig $E <<'EOF'
$fn:"f"() -> int64 { $ret 1; }
$fn:"f"(int64 a) -> int64 { $ret a; }   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d r_dup_main $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 1; }   #@ERR
EOF
d r_dup_local $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 x <- 1;
    $var: int64 x <- 2;   #@ERR
    $ret x;
}
EOF
d r_dup_local_nested_block $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 x <- 1;
    $if (1) {
        $var: int64 x <- 2;   #@ERR
    }
    $ret x;
}
EOF
d r_local_dups_param $E <<'EOF'
$fn:"f"(int64 a) -> int64 {
    $var: int64 a <- 2;   #@ERR
    $ret a;
}
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d r_dup_param $E <<'EOF'
$fn:"f"(int64 a, int64 a) -> int64 { $ret a; }   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d r_fn_and_buf_same_name $E <<'EOF'
$buf[uint8:8] thing;
$fn:"thing"() -> int64 { $ret 1; }   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d r_buf_and_struct_same_name $E <<'EOF'
$struct: thing { int64 a; }
$buf[uint8:8] thing;   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d r_struct_and_fn_same_name $E <<'EOF'
$struct: thing { int64 a; }
$fn:"thing"() -> int64 { $ret 1; }   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF

# ------------------------------------------------------------------ dunders and Language-1-only constructs
d x_dunder_var $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 __x__ <- 1;   #@ERR
    $ret 0;
}
EOF
d x_dunder_fn_name $E <<'EOF'
$fn:"__main__"() -> int64 { $ret 0; }   #@ERR
EOF
d x_dunder_use $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret __init__;   #@ERR
}
EOF
d x_dunder_param $E <<'EOF'
$fn:"f"(int64 __self__) -> int64 { $ret 0; }   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d x_dunder_struct_field $E <<'EOF'
$struct: S { int64 __f__; }   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d x_cls $E <<'EOF'
$cls: Foo { }   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d x_cls_in_fn $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $cls: Foo { }   #@ERR
    $ret 0;
}
EOF
d x_stmac $E <<'EOF'
$stmac: M { }   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d x_import $E <<'EOF'
$import "std";   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d x_trait $E <<'EOF'
$trait: T { }   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d x_async $E <<'EOF'
$async: A { }   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d x_for $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $for (1) { }   #@ERR
    $ret 0;
}
EOF
d x_float_literal $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 x <- 1.5;   #@ERR
    $ret 0;
}
EOF
d x_float_exponent $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 x <- 1e3;   #@ERR
    $ret 0;
}
EOF
d x_float_type $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: float64 x <- 1;   #@ERR
    $ret 0;
}
EOF
d x_float_fn_type $E <<'EOF'
$fn:"f"(float32 a) -> int64 { $ret 0; }   #@ERR
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
d x_generic_type $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: List<int64> x <- 0;   #@ERR
    $ret 0;
}
EOF
d x_array_type $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64[4] x <- 0;   #@ERR
    $ret 0;
}
EOF
d x_char_literal $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 x <- 'a';   #@ERR
    $ret 0;
}
EOF
d x_unknown_keyword $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $switch (1) { }   #@ERR
    $ret 0;
}
EOF
d x_keyword_as_ident $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 $x <- 1;   #@ERR
    $ret 0;
}
EOF
d x_string_as_operand $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret "a" "b";   #@ERR
}
EOF

# ------------------------------------------------------------------ lexical errors and exact line numbers
dl l_bad_escape_q $E 2 <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $sys_write(1, "bad \q escape", 12);
    $ret 0;
}
EOF
dl l_bad_escape_x $E 2 <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $sys_write(1, "bad \xZZ escape", 12);
    $ret 0;
}
EOF
dl l_bad_escape_x_short $E 2 <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $sys_write(1, "bad \x4", 5);
    $ret 0;
}
EOF
dl l_unterminated_string $E 2 <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $sys_write(1, "no end, 5);
    $ret 0;
}
EOF
dp l_unterminated_string_eof $E 1 '$fn:"main'
dl l_unterminated_block_comment $E 2 <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    /? never closed
    $ret 0;
}
EOF
dl l_unterminated_block_line_five $E 4 <<'EOF'
# one
# two

$fn:"main"(int64 argc, ptr argv) -> int64 { /? open
$ret 0; }
EOF
d l_bad_char_at $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 x <- 1 @ 2;   #@ERR
    $ret 0;
}
EOF
d l_bad_char_backtick $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 x <- `1;   #@ERR
    $ret 0;
}
EOF
d l_bad_char_backslash $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    \ $ret 0;   #@ERR
}
EOF
dp l_nul_byte $E 2 '$fn:"main"(int64 argc, ptr argv) -> int64 {\n    $ret 0;\000\n}\n'
dp l_high_byte_outside_string $E 2 '$fn:"main"(int64 argc, ptr argv) -> int64 {\n    $ret 0; \303\251\n}\n'
d l_int_overflow_dec $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret 18446744073709551616;   #@ERR
}
EOF
d l_int_overflow_hex $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret 0x1FFFFFFFFFFFFFFFF;   #@ERR
}
EOF
d l_int_overflow_bin $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret 0b11111111111111111111111111111111111111111111111111111111111111111;   #@ERR
}
EOF
d l_int_bad_hex_digit $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret 0xG1;   #@ERR
}
EOF
d l_int_empty_hex $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret 0x;   #@ERR
}
EOF
d l_int_bad_bin_digit $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret 0b102;   #@ERR
}
EOF
d l_int_letters_after_digits $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret 12ab;   #@ERR
}
EOF
d l_int_trailing_underscore $E <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret 12_;   #@ERR
}
EOF
d l_ident_sixty_one $E <<EOF
\$fn:"main"(int64 argc, ptr argv) -> int64 {
    \$var: int64 $(awk 'BEGIN{ for (i = 0; i < 61; i++) printf "a" }') <- 1;   #@ERR
    \$ret 0;
}
EOF
d l_ident_sixty_one_use $E <<EOF
\$fn:"main"(int64 argc, ptr argv) -> int64 {
    \$ret $(awk 'BEGIN{ for (i = 0; i < 61; i++) printf "b" }');   #@ERR
}
EOF
d l_fn_name_sixty_one $E <<EOF
\$fn:"$(awk 'BEGIN{ for (i = 0; i < 61; i++) printf "c" }')"() -> int64 { \$ret 0; }   #@ERR
EOF
# line numbers after assorted prefixes
dp l_line_crlf $E 5 '$fn:"main"(int64 argc, ptr argv) -> int64 {\r\n    # c\r\n\r\n    $var: int64 x <- 1;\r\n    $ret @;\r\n}\r\n'
dp l_line_crlf_block $E 6 '/? a\r\nb\r\nc ?/\r\n$fn:"main"(int64 argc, ptr argv) -> int64 {\r\n\r\n    $ret @;\r\n}\r\n'
dp l_line_tabs $E 3 '\t$fn:"main"(int64 argc, ptr argv)\t->\tint64\t{\n\t\t\n\t\t$ret 0;\t\t\t@\n}\n'
dp l_line_after_comments $E 6 '# 1\n# 2\n# 3\n# 4\n# 5\n$ret @;\n'
dp l_line_after_block $E 7 '/? 1\n2\n3\n4 ?/\n\n\n$fn:"main"() -> int64 { $ret @; }\n'
dp l_line_after_block_same_line $E 3 '/? a ?/ /? b\nc ?/\n$fn:"main"() -> int64 { $ret @; }\n'
dp l_line_after_strings $E 4 '$fn:"main"(int64 argc, ptr argv) -> int64 {\n    $sys_write(1, "a\\n", 2); $sys_write(1, "b#c", 3);\n\n    $ret @;\n}\n'
dp l_line_cr_only $E 1 '$fn:"main"(int64 argc, ptr argv) -> int64 {\r    $ret @;\r}\r'
dp l_line_no_trailing_newline $E 3 '$fn:"main"(int64 argc, ptr argv) -> int64 {\n    $ret 0;\n} @'
awk 'BEGIN{ for (i = 0; i < 100; i++) printf "\n"; printf "@\n" }' > l_line_blank_lines_one_hundred.vtra; echo "l_line_blank_lines_one_hundred $E 101" >> diag.tbl
dp l_line_long_line $E 2 '# %s\n@\n' "$(awk 'BEGIN{ for (i = 0; i < 5000; i++) printf "x" }')"

# ------------------------------------------------------------------ whole-program errors
: > p_empty_file.vtra; echo "p_empty_file ERR_BOOT_004 *" >> diag.tbl
dl p_only_comments ERR_BOOT_004 '*' <<'EOF'
# nothing here
/? at all ?/
EOF
dl p_no_main ERR_BOOT_004 '*' <<'EOF'
$fn:"helper"() -> int64 { $ret 1; }
EOF
dl p_main_wrong_case ERR_BOOT_004 '*' <<'EOF'
$fn:"Main"(int64 argc, ptr argv) -> int64 { $ret 0; }
EOF
dl p_only_struct ERR_BOOT_004 '*' <<'EOF'
$struct: S { int64 a; }
$buf[uint8:16] b;
EOF
dl p_unresolved_call ERR_BOOT_004 '*' <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret nowhere(1);
}
EOF
dl p_unresolved_call_twice ERR_BOOT_004 '*' <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    nowhere();
    nowhere();
    $ret 0;
}
EOF
dl p_unresolved_mutual ERR_BOOT_004 '*' <<'EOF'
$fn:"a"() -> int64 { $ret b(); }
$fn:"main"(int64 argc, ptr argv) -> int64 { $ret a(); }
EOF

# a valid program used by the I/O-failure cases of run.sh (not in the table)
cat > ok_min.vtra <<'EOP'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret 0;
}
EOP
echo "gen.sh: $(wc -l < diag.tbl | tr -d ' ') diagnostic cases"
