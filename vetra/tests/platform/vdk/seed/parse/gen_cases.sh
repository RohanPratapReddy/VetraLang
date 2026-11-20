#!/bin/sh
# gen_cases.sh : regenerates every parse/*.vtra, *.ok and *.err case in this directory (run from anywhere).
# acc NAME      : accept case (source on stdin) -> NAME.vtra + NAME.ok
# rej NAME TAG LINE MESSAGE : reject case (source on stdin) -> NAME.vtra + NAME.err holding the exact expected stderr line
# The expected diagnostics are written by hand here (they are NOT captured from the compiler).
HERE=$(cd "$(dirname "$0")" && pwd)
cd "$HERE" || exit 1
rm -f ./*.vtra ./*.ok ./*.err
acc() { cat > "$1.vtra"; : > "$1.ok"; }
rej() { cat > "$1.vtra"; printf '[ERR_BOOT_%s] %s (%s.vtra:%s)\n' "$2" "$4" "$1" "$3" > "$1.err"; }

# ================================================================ accept: every grammar production
acc a_minimal <<'EOF'
$fn:"main"() -> int64 { $ret 0; }
EOF
acc a_main_argc_argv <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret argc;
}
EOF
acc a_struct_empty <<'EOF'
$struct: E { }
$fn:"main"() -> int64 { $ret 0; }
EOF
acc a_struct_fields <<'EOF'
$struct: P { int64 x; uint64 y; uint8 z; bool b; ptr p; }
$fn:"main"() -> int64 { $ret 0; }
EOF
acc a_struct_nested_type <<'EOF'
$struct: A { int64 v; }
$struct: B { A inner; ptr next; B self; }
$fn:"main"() -> int64 { $ret 0; }
EOF
acc a_buf <<'EOF'
$buf[uint8:16] b1;
$buf[uint8:0x20] b2;
$buf[uint8:0b101] b3;
$buf[uint8:1_000] b4;
$fn:"main"() -> int64 { $ret 0; }
EOF
acc a_fn_void <<'EOF'
$fn:"f"() { $ret; }
$fn:"g"() -> void { }
$fn:"main"() -> int64 { f(); g(); $ret 0; }
EOF
acc a_fn_six_params <<'EOF'
$fn:"f"(int64 a, uint64 b, uint8 c, bool d, ptr e, int64 f) -> int64 { $ret a; }
$fn:"main"() -> int64 { $ret f(1, 2, 3, true, 5, 6); }
EOF
acc a_var_all_types <<'EOF'
$struct: S { int64 v; }
$fn:"main"() -> int64 {
    $var: int64 a <- 1;
    $var: uint64 b <- 2;
    $var: uint8 c <- 3;
    $var: bool d <- true;
    $var: ptr e <- 0;
    $var: S s <- 0;
    $ret a;
}
EOF
acc a_assign <<'EOF'
$struct: S { int64 v; ptr q; }
$fn:"main"() -> int64 {
    $var: int64 a <- 1;
    $var: S s <- 0;
    a <- a + 1;
    s.v <- a;
    s.q <- 0;
    $ret a;
}
EOF
acc a_if <<'EOF'
$fn:"main"() -> int64 {
    $if (1) { $ret 1; }
    $ret 0;
}
EOF
acc a_if_else <<'EOF'
$fn:"main"() -> int64 {
    $if (1) { $ret 1; } $else { $ret 2; }
    $ret 0;
}
EOF
acc a_else_if_chain <<'EOF'
$fn:"main"(int64 n) -> int64 {
    $if (n == 0) { $ret 10; }
    $else $if (n == 1) { $ret 11; }
    $else $if (n == 2) { $ret 12; }
    $else { $ret 13; }
    $ret 0;
}
EOF
acc a_while <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 i <- 0;
    $while (i < 10) { i <- i + 1; }
    $ret i;
}
EOF
acc a_break_continue <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 i <- 0;
    $while (1) {
        i <- i + 1;
        $if (i == 3) { $continue; }
        $if (i > 5) { $break; }
    }
    $ret i;
}
EOF
acc a_nested_loops <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 i <- 0;
    $var: int64 j <- 0;
    $while (i < 3) {
        j <- 0;
        $while (j < 3) { j <- j + 1; $if (j == 2) { $break; } }
        i <- i + 1;
        $if (i == 2) { $continue; }
    }
    $ret i;
}
EOF
acc a_ret_void <<'EOF'
$fn:"f"(int64 x) -> void { $if (x) { $ret; } }
$fn:"main"() -> int64 { f(1); $ret 0; }
EOF
acc a_expr_stmt <<'EOF'
$fn:"f"() -> int64 { $ret 1; }
$fn:"main"() -> int64 { f(); 1 + 2; (3); $ret 0; }
EOF
acc a_all_binops <<'EOF'
$fn:"main"(int64 a, int64 b) -> int64 {
    $var: int64 r <- a + b - a * b;
    r <- r // 3;
    r <- r % 5;
    r <- r & 7;
    r <- r | 1;
    r <- r ^ 2;
    r <- r <&s 1;
    r <- r >&s 1;
    $var: bool c <- a == b;
    c <- a != b;
    c <- a < b;
    c <- a <= b;
    c <- a > b;
    c <- a >= b;
    c <- a && b;
    c <- a || b;
    $ret r;
}
EOF
acc a_unary <<'EOF'
$fn:"main"(int64 a) -> int64 { $ret - - a + ~a + !a + -(~(!a)); }
EOF
acc a_parens_precedence <<'EOF'
$fn:"main"(int64 a, int64 b, int64 c) -> int64 {
    $ret ((a + b) * c) - (a // (b + 1)) + (a % (c + 1));
}
EOF
acc a_literals <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 a <- 0xFF + 0b11 + 1_0 + 0x7FFFFFFFFFFFFFFF + 0xFFFFFFFFFFFFFFFF;
    $var: bool t <- true;
    $var: bool f <- false;
    $var: ptr s <- "str\n\t\"\\\0\x41";
    $ret a;
}
EOF
acc a_intrinsics <<'EOF'
$buf[uint8:64] b;
$fn:"main"() -> int64 {
    $var: int64 k <- 0;
    store_u8(b, 65);
    store_i64(b + 8, 1234);
    $var: int64 x <- load_u8(b) + load_i64(b + 8);
    $var: ptr p <- addr_of(k);
    $ret x;
}
EOF
acc a_sys_all <<'EOF'
$buf[uint8:64] b;
$fn:"main"() -> int64 {
    $var: int64 fd <- $sys_open("/dev/null", 0, 0);
    $var: int64 n <- $sys_read(fd, b, 8);
    n <- $sys_write(1, "", 0);
    n <- $sys_close(fd);
    $var: ptr m <- $sys_mmap(4096);
    $sys_exit(0);
    $ret 0;
}
EOF
acc a_forward_call <<'EOF'
$fn:"main"() -> int64 { $ret later(1, 2); }
$fn:"later"(int64 a, int64 b) -> int64 { $ret a + b; }
EOF
acc a_recursion <<'EOF'
$fn:"f"(int64 n) -> int64 { $if (n == 0) { $ret 0; } $ret f(n - 1); }
$fn:"main"() -> int64 { $ret f(3); }
EOF
acc a_mutual_recursion <<'EOF'
$fn:"even"(int64 n) -> int64 { $if (n == 0) { $ret 1; } $ret odd(n - 1); }
$fn:"odd"(int64 n) -> int64 { $if (n == 0) { $ret 0; } $ret even(n - 1); }
$fn:"main"() -> int64 { $ret even(10); }
EOF
acc a_comments <<'EOF'
# line comment
$fn:"main"() -> int64 { # trailing
    /? block
       comment ?/
    $ret /? inline ?/ 0;
}
EOF
acc a_struct_param_field_read <<'EOF'
$struct: P { int64 x; int64 y; }
$fn:"sum"(P p) -> int64 { $ret p.x + p.y; }
$fn:"main"() -> int64 { $var: P p <- 0; $ret sum(p); }
EOF
acc a_buf_as_pointer <<'EOF'
$buf[uint8:8] b;
$fn:"f"(ptr p) -> int64 { $ret load_u8(p); }
$fn:"main"() -> int64 { $ret f(b) + f(b + 1); }
EOF
acc a_eq_chain_ok <<'EOF'
$fn:"main"(int64 a, int64 b, int64 c) -> int64 { $ret a == b == c; }
EOF
acc a_rel_parenthesized <<'EOF'
$fn:"main"(int64 a, int64 b, int64 c) -> int64 { $ret (a < b) < c; }
EOF
acc a_shift_rel_mix <<'EOF'
$fn:"main"(int64 a, int64 b) -> int64 { $ret a <&s 1 < b >&s 2; }
EOF
acc a_ret_in_while <<'EOF'
$fn:"main"() -> int64 {
    $while (1) { $ret 3; }
    $ret 0;
}
EOF
acc a_logical_nested <<'EOF'
$fn:"main"(int64 a, int64 b, int64 c) -> int64 { $ret a && b || c && !a || (b || c) && a; }
EOF
acc a_semicolon_heavy_main_void_fns <<'EOF'
$fn:"a"() { }
$fn:"b"() { a(); a(); }
$fn:"main"() -> int64 { b(); $ret 0; }
EOF
acc a_var_in_loop_body <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 i <- 0;
    $while (i < 3) { $var: int64 t <- i * 2; i <- i + t + 1; }
    $ret i;
}
EOF
acc a_param_assign <<'EOF'
$fn:"f"(int64 n) -> int64 { n <- n + 1; $ret n; }
$fn:"main"() -> int64 { $ret f(1); }
EOF
acc a_global_shadow_by_local <<'EOF'
$buf[uint8:8] b;
$fn:"main"() -> int64 { $var: int64 b <- 1; $ret b; }
EOF
acc a_deep_loops <<'EOF'
$fn:"main"() -> int64 {
    $while (0) { $while (0) { $while (0) { $while (0) { $break; } } } }
    $ret 0;
}
EOF

# ================================================================ reject: ERR_BOOT_001 grammar / semantic errors
rej r_rel_chain 001 2 "comparison operators cannot be chained" <<'EOF'
$fn:"main"(int64 a, int64 b, int64 c) -> int64 {
    $ret a < b < c;
}
EOF
rej r_rel_chain_mixed 001 2 "comparison operators cannot be chained" <<'EOF'
$fn:"main"(int64 a, int64 b, int64 c) -> int64 {
    $ret a <= b > c;
}
EOF
rej r_rel_chain_after_add 001 2 "comparison operators cannot be chained" <<'EOF'
$fn:"main"(int64 a, int64 b, int64 c) -> int64 {
    $ret a + 1 < b * 2 >= c;
}
EOF
rej r_slash_operator 001 2 "'/' is not an operator in Vetra-0; use // for floor division" <<'EOF'
$fn:"main"(int64 a) -> int64 {
    $ret a / 2;
}
EOF
rej r_shl_operator 001 2 "expected an expression" <<'EOF'
$fn:"main"(int64 a) -> int64 {
    $ret a << 2;
}
EOF
rej r_shr_operator 001 2 "expected an expression" <<'EOF'
$fn:"main"(int64 a) -> int64 {
    $ret a >> 2;
}
EOF
rej r_eq_assign 001 3 "'=' is not an operator in Vetra-0; use <- to assign and == to compare" <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 a <- 1;
    a = 2;
    $ret a;
}
EOF
rej r_unknown_name_expr 001 2 "unknown name" <<'EOF'
$fn:"main"() -> int64 {
    $ret nosuch;
}
EOF
rej r_unknown_name_assign 001 2 "unknown name" <<'EOF'
$fn:"main"() -> int64 {
    nosuch <- 1;
    $ret 0;
}
EOF
rej r_use_before_decl 001 2 "unknown name" <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 a <- a + 1;
    $ret a;
}
EOF
rej r_local_out_of_function 001 5 "unknown name" <<'EOF'
$fn:"f"() -> int64 {
    $var: int64 secret <- 1;
    $ret secret;
}
$fn:"main"() -> int64 { $ret secret; }
EOF
rej r_arity_too_many 001 2 "wrong number of arguments in call" <<'EOF'
$fn:"f"(int64 a) -> int64 { $ret a; }
$fn:"main"() -> int64 { $ret f(1, 2); }
EOF
rej r_arity_too_few 001 2 "wrong number of arguments in call" <<'EOF'
$fn:"f"(int64 a, int64 b) -> int64 { $ret a; }
$fn:"main"() -> int64 { $ret f(1); }
EOF
rej r_arity_forward_vs_call 001 3 "wrong number of arguments in call" <<'EOF'
$fn:"main"() -> int64 {
    f(1);
    f(1, 2);
    $ret 0;
}
$fn:"f"(int64 a) -> void { }
EOF
rej r_arity_forward_vs_def 001 1 "wrong number of arguments in call" <<'EOF'
$fn:"main"() -> int64 { $ret f(1, 2); }
$fn:"f"(int64 a) -> int64 { $ret a; }
EOF
rej r_seven_args 001 3 "more than 6 call arguments" <<'EOF'
$fn:"f"(int64 a) -> int64 { $ret a; }
$fn:"main"() -> int64 {
    $ret f(1, 2, 3, 4, 5, 6, 7);
}
EOF
rej r_seven_params 001 1 "more than 6 parameters" <<'EOF'
$fn:"f"(int64 a, int64 b, int64 c, int64 d, int64 e, int64 f, int64 g) -> int64 { $ret a; }
$fn:"main"() -> int64 { $ret 0; }
EOF
rej r_unknown_type_var 001 2 "unknown type name" <<'EOF'
$fn:"main"() -> int64 {
    $var: Nosuch x <- 0;
    $ret 0;
}
EOF
rej r_unknown_type_param 001 1 "unknown type name" <<'EOF'
$fn:"f"(Nosuch x) -> int64 { $ret 0; }
EOF
rej r_unknown_type_ret 001 1 "unknown type name" <<'EOF'
$fn:"f"() -> Nosuch { }
EOF
rej r_type_float_thirty_two 001 2 "unsupported Language-1 type: float32" <<'EOF'
$fn:"main"() -> int64 {
    $var: float32 x <- 0;
    $ret 0;
}
EOF
rej r_type_int_thirty_two_field 001 1 "unsupported Language-1 type: int32" <<'EOF'
$struct: S { int32 v; }
EOF
rej r_type_generic 001 2 "unsupported Language-1 construct: generic type arguments" <<'EOF'
$fn:"main"() -> int64 {
    $var: Vec<int64> x <- 0;
    $ret 0;
}
EOF
rej r_void_var 001 2 "void is not a valid variable type" <<'EOF'
$fn:"main"() -> int64 {
    $var: void x <- 0;
    $ret 0;
}
EOF
rej r_void_param 001 1 "void is not a valid parameter type" <<'EOF'
$fn:"f"(void x) -> int64 { $ret 0; }
EOF
rej r_void_field 001 1 "void is not a valid field type" <<'EOF'
$struct: S { void v; }
EOF
rej r_redef_var 001 3 "redefinition of a parameter or local variable in the same function" <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 a <- 1;
    $var: int64 a <- 2;
    $ret a;
}
EOF
rej r_redef_var_param 001 2 "redefinition of a parameter or local variable in the same function" <<'EOF'
$fn:"f"(int64 a) -> int64 {
    $var: int64 a <- 2;
    $ret a;
}
EOF
rej r_redef_param 001 1 "redefinition of a parameter or local variable in the same function" <<'EOF'
$fn:"f"(int64 a, int64 a) -> int64 { $ret a; }
EOF
rej r_redef_function 001 2 "function is defined twice" <<'EOF'
$fn:"f"() -> int64 { $ret 1; }
$fn:"f"() -> int64 { $ret 2; }
$fn:"main"() -> int64 { $ret 0; }
EOF
rej r_redef_struct 001 2 "name is already declared" <<'EOF'
$struct: S { int64 a; }
$struct: S { int64 b; }
EOF
rej r_redef_buf 001 2 "name is already declared" <<'EOF'
$buf[uint8:8] b;
$buf[uint8:8] b;
EOF
rej r_redef_buf_as_struct 001 2 "name is already declared" <<'EOF'
$buf[uint8:8] S;
$struct: S { int64 a; }
EOF
rej r_fn_name_is_struct 001 2 "function name is already declared as something else" <<'EOF'
$struct: S { int64 a; }
$fn:"S"() -> int64 { $ret 0; }
EOF
rej r_missing_return_empty 001 1 "missing return at the end of a non-void function" <<'EOF'
$fn:"main"() -> int64 { }
EOF
rej r_missing_return_assign 001 4 "missing return at the end of a non-void function" <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 a <- 1;
    a <- 2;
}
EOF
rej r_missing_return_if_else 001 4 "missing return at the end of a non-void function" <<'EOF'
$fn:"main"(int64 a) -> int64 {
    $if (a) { $ret 1; } $else { $ret 2; }
    # both branches return, but only a final $ret counts (structural check)
}
EOF
rej r_missing_return_nested_ret 001 3 "missing return at the end of a non-void function" <<'EOF'
$fn:"main"(int64 a) -> int64 {
    $while (a) { $ret 1; }
}
EOF
rej r_break_outside 001 2 "\$break outside of a loop" <<'EOF'
$fn:"main"() -> int64 {
    $break;
    $ret 0;
}
EOF
rej r_continue_outside 001 2 "\$continue outside of a loop" <<'EOF'
$fn:"main"() -> int64 {
    $if (1) { $continue; }
    $ret 0;
}
EOF
rej r_break_after_loop 001 3 "\$break outside of a loop" <<'EOF'
$fn:"main"() -> int64 {
    $while (0) { }
    $break;
    $ret 0;
}
EOF
rej r_assign_literal 001 2 "the left side of <- must be a variable or a struct field" <<'EOF'
$fn:"main"() -> int64 {
    1 <- 2;
    $ret 0;
}
EOF
rej r_assign_call 001 3 "the left side of <- must be a variable or a struct field" <<'EOF'
$fn:"f"() -> int64 { $ret 0; }
$fn:"main"() -> int64 {
    f() <- 2;
    $ret 0;
}
EOF
rej r_assign_buf 001 3 "the left side of <- must be a variable or a struct field" <<'EOF'
$buf[uint8:8] b;
$fn:"main"() -> int64 {
    b <- 2;
    $ret 0;
}
EOF
rej r_assign_function 001 3 "the left side of <- must be a variable or a struct field" <<'EOF'
$fn:"f"() -> int64 { $ret 0; }
$fn:"main"() -> int64 {
    f <- 2;
    $ret 0;
}
EOF
rej r_assign_expr_lhs 001 3 "the left side of <- must be a variable or a struct field" <<'EOF'
$fn:"main"(int64 a) -> int64 {
    $var: int64 b <- 1;
    a + b <- 2;
    $ret 0;
}
EOF
rej r_field_unknown_read 001 3 "unknown struct field" <<'EOF'
$struct: S { int64 a; }
$fn:"main"(S s) -> int64 {
    $ret s.nosuch;
}
EOF
rej r_field_unknown_assign 001 3 "unknown struct field" <<'EOF'
$struct: S { int64 a; }
$fn:"main"(S s) -> int64 {
    s.nosuch <- 1;
    $ret 0;
}
EOF
rej r_field_on_int 001 2 "field access on a value that is not a struct" <<'EOF'
$fn:"main"(int64 a) -> int64 {
    $ret a.x;
}
EOF
rej r_field_assign_on_int 001 2 "field assignment on a value that is not a struct" <<'EOF'
$fn:"main"(int64 a) -> int64 {
    a.x <- 1;
    $ret 0;
}
EOF
rej r_field_on_buf 001 3 "field access on a value that is not a struct" <<'EOF'
$buf[uint8:8] b;
$fn:"main"() -> int64 {
    $ret b.x;
}
EOF
rej r_field_duplicate 001 2 "duplicate struct field" <<'EOF'
$struct: S { int64 a;
    int64 a; }
EOF
rej r_dunder_ident 001 2 "dunder identifier (__x__) is not allowed in Vetra-0" <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 __x__ <- 1;
    $ret 0;
}
EOF
rej r_keyword_cls 001 1 "unknown \$-keyword" <<'EOF'
$cls: Foo { }
EOF
rej r_keyword_stmac 001 1 "unknown \$-keyword" <<'EOF'
$stmac: M { }
EOF
rej r_keyword_import 001 1 "unknown \$-keyword" <<'EOF'
$import: "x";
EOF
rej r_float_literal 001 2 "unsupported Language-1 construct: floating-point literal" <<'EOF'
$fn:"main"() -> int64 {
    $ret 1.5;
}
EOF
rej r_top_level_stmt 001 1 "expected a declaration (\$struct, \$buf or \$fn) at the top level" <<'EOF'
$var: int64 x <- 1;
EOF
rej r_top_level_ident 001 1 "expected a declaration (\$struct, \$buf or \$fn) at the top level" <<'EOF'
foo
EOF
rej r_missing_semicolon 001 3 "expected ';'" <<'EOF'
$fn:"main"() -> int64 {
    $ret 1
}
EOF
rej r_missing_semicolon_var 001 3 "expected ';'" <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 a <- 1
    $ret a;
}
EOF
rej r_missing_rbrace 001 3 "unexpected end of file inside a block (missing })" <<'EOF'
$fn:"main"() -> int64 {
    $ret 1;
EOF
rej r_missing_lparen_if 001 2 "expected '('" <<'EOF'
$fn:"main"() -> int64 {
    $if 1 { $ret 1; }
    $ret 0;
}
EOF
rej r_missing_rparen 001 2 "expected ')'" <<'EOF'
$fn:"main"() -> int64 {
    $ret (1 + 2;
}
EOF
rej r_missing_arrow_type 001 1 "expected identifier" <<'EOF'
$fn:"main"() -> { }
EOF
rej r_missing_fn_colon 001 1 "expected ':'" <<'EOF'
$fn "main"() { }
EOF
rej r_fn_name_not_string 001 1 "expected string literal" <<'EOF'
$fn:main() { }
EOF
rej r_var_no_init 001 2 "expected '<-'" <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 a;
    $ret 0;
}
EOF
rej r_var_no_colon 001 2 "expected ':'" <<'EOF'
$fn:"main"() -> int64 {
    $var int64 a <- 1;
    $ret 0;
}
EOF
rej r_stray_else 001 2 "\$else without a matching \$if" <<'EOF'
$fn:"main"() -> int64 {
    $else { }
    $ret 0;
}
EOF
rej r_else_bad 001 1 "expected { or \$if after \$else" <<'EOF'
$fn:"main"(int64 a) -> int64 { $if (a) { } $else $ret 1;
    $ret 0;
}
EOF
rej r_decl_in_function 001 2 "declarations are not allowed inside a function body" <<'EOF'
$fn:"main"() -> int64 {
    $fn:"inner"() { }
    $ret 0;
}
EOF
rej r_struct_in_function 001 2 "declarations are not allowed inside a function body" <<'EOF'
$fn:"main"() -> int64 {
    $struct: S { }
    $ret 0;
}
EOF
rej r_bare_block 001 2 "a bare block is not a statement" <<'EOF'
$fn:"main"() -> int64 {
    { }
    $ret 0;
}
EOF
rej r_ret_value_in_void 001 1 "a void function cannot return a value" <<'EOF'
$fn:"f"() { $ret 1; }
EOF
rej r_ret_no_value 001 1 "a non-void function must return a value" <<'EOF'
$fn:"f"() -> int64 { $ret; }
EOF
rej r_empty_expr 001 2 "expected an expression" <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 a <- ;
    $ret 0;
}
EOF
rej r_trailing_comma_arg 001 2 "expected an expression" <<'EOF'
$fn:"f"(int64 a) -> int64 { $ret a; }
$fn:"main"() -> int64 { $ret f(1,); }
EOF
rej r_keyword_in_expr 001 2 "expected an expression" <<'EOF'
$fn:"main"() -> int64 {
    $ret $if;
}
EOF
rej r_call_non_function 001 3 "called name is not a function" <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 x <- 1;
    $ret x(1);
}
EOF
rej r_function_as_value 001 2 "a function name is not a value (call it with arguments)" <<'EOF'
$fn:"f"() -> int64 { $ret 0; }
$fn:"main"() -> int64 { $ret f; }
EOF
rej r_struct_as_value 001 2 "a struct name is not a value" <<'EOF'
$struct: S { int64 a; }
$fn:"main"() -> int64 { $ret S; }
EOF
rej r_buf_elem_type 001 1 "buffer element type must be uint8" <<'EOF'
$buf[int64:8] b;
EOF
rej r_buf_size_zero 001 1 "buffer size must be at least 1" <<'EOF'
$buf[uint8:0] b;
EOF
rej r_buf_size_ident 001 1 "expected integer literal" <<'EOF'
$buf[uint8:n] b;
EOF
rej r_buf_no_semicolon 001 2 "expected ';'" <<'EOF'
$buf[uint8:8] b
$fn:"main"() { }
EOF
rej r_fn_reserved_name 001 1 "function name is reserved for an intrinsic" <<'EOF'
$fn:"load_u8"(ptr p) -> int64 { $ret 0; }
EOF
rej r_fn_invalid_name_empty 001 1 "function name is not a valid identifier" <<'EOF'
$fn:""() { }
EOF
rej r_fn_invalid_name_chars 001 1 "function name is not a valid identifier" <<'EOF'
$fn:"a b"() { }
EOF
rej r_fn_invalid_name_digit 001 1 "function name is not a valid identifier" <<'EOF'
$fn:"1a"() { }
EOF
rej r_fn_invalid_name_dunder 001 1 "function name is not a valid identifier" <<'EOF'
$fn:"__init__"() { }
EOF
rej r_intrinsic_arity_load 001 2 "wrong number of arguments for an intrinsic" <<'EOF'
$fn:"main"() -> int64 {
    $ret load_u8(1, 2);
}
EOF
rej r_intrinsic_arity_store 001 2 "wrong number of arguments for an intrinsic" <<'EOF'
$fn:"main"() -> int64 {
    store_u8(1);
    $ret 0;
}
EOF
rej r_intrinsic_arity_store_three 001 2 "wrong number of arguments for an intrinsic" <<'EOF'
$fn:"main"() -> int64 {
    store_i64(1, 2, 3);
    $ret 0;
}
EOF
rej r_sys_arity_write 001 2 "wrong number of arguments for an intrinsic" <<'EOF'
$fn:"main"() -> int64 {
    $ret $sys_write(1, 2);
}
EOF
rej r_sys_arity_exit 001 2 "wrong number of arguments for an intrinsic" <<'EOF'
$fn:"main"() -> int64 {
    $sys_exit();
    $ret 0;
}
EOF
rej r_addr_of_literal 001 2 "addr_of needs the name of a local variable or parameter" <<'EOF'
$fn:"main"() -> int64 {
    $ret addr_of(1);
}
EOF
rej r_addr_of_buf 001 3 "addr_of needs the name of a local variable or parameter" <<'EOF'
$buf[uint8:8] b;
$fn:"main"() -> int64 {
    $ret addr_of(b);
}
EOF
rej r_lex_bad_int 001 2 "malformed integer literal" <<'EOF'
$fn:"main"() -> int64 {
    $ret 12ab;
}
EOF
rej r_lex_int_overflow 001 2 "integer literal does not fit in 64 bits" <<'EOF'
$fn:"main"() -> int64 {
    $ret 0x1FFFFFFFFFFFFFFFF;
}
EOF
rej r_lex_unterminated_string 001 2 "newline in string literal" <<'EOF'
$fn:"main"() -> int64 {
    $ret "abc;
}
EOF
rej r_lex_block_comment 001 2 "unterminated block comment" <<'EOF'
$fn:"main"() -> int64 {
    /? never closed
}
EOF
rej r_line_after_comments 001 6 "unknown name" <<'EOF'
# one
/? two
three ?/
$fn:"main"() -> int64 {
    # five
    $ret nosuch;
}
EOF


# ---- block scoping, declaration pre-scan, typing rules (review items D01-D12)
acc a_block_sibling_reuse <<'EOF'
$fn:"main"() -> int64 {
    $if (1) { $var: int64 t <- 1; }
    $if (1) { $var: int64 t <- 2; }
    $while (0) { $var: int64 t <- 3; }
    $ret 0;
}
EOF
acc a_block_outer_after_inner_closed <<'EOF'
$fn:"main"() -> int64 {
    $if (1) { $var: int64 t <- 1; }
    $var: int64 t <- 5;
    $ret t;
}
EOF
acc a_struct_use_before_definition <<'EOF'
$fn:"f"(S s) -> int64 { $ret s.v; }
$struct: S { int64 v; T next; }
$struct: T { S back; int64 w; }
$fn:"main"() -> int64 { $var: S s <- 0; $var: T t <- s.next; $ret f(s) + t.w; }
EOF
acc a_struct_mutually_recursive <<'EOF'
$struct: A { B b; int64 x; }
$struct: B { A a; int64 y; }
$fn:"main"() -> int64 { $ret 0; }
EOF
acc a_forward_call_types <<'EOF'
$fn:"main"() -> int64 { $var: uint64 r <- later(1, 2); $ret r > 5; }
$fn:"later"(int64 a, int64 b) -> uint64 { $ret 0x9000000000000000; }
EOF
acc a_local_named_like_function <<'EOF'
$fn:"main"() -> int64 { $var: int64 f <- 3; $ret f(); }
$fn:"f"() -> int64 { $ret 7; }
EOF
acc a_ptr_difference <<'EOF'
$fn:"main"(ptr p, ptr q) -> int64 { $ret (p - q) < 0; }
EOF
acc a_literal_adoption <<'EOF'
$fn:"main"(uint64 big) -> int64 { $ret (5 < big) + (7 // big) + (big >&s 1) + (1 + 2 < big); }
EOF
acc a_void_main_expression_statement <<'EOF'
$fn:"main"() { 77 + 1; }
EOF
acc a_narrowing <<'EOF'
$struct: N { uint8 b; bool f; }
$fn:"g"(uint8 a, bool c) -> uint8 { $ret a + 1; }
$fn:"h"(int64 x) -> bool { $ret x; }
$fn:"main"() -> int64 {
    $var: N n <- 0;
    $var: uint8 u <- 300;
    u <- u + 1;
    n.b <- u;
    n.f <- 5;
    $ret g(255, 3) + h(9);
}
EOF
acc a_long_else_if_chain <<'EOF'
$fn:"main"(int64 a) -> int64 {
    $if (a == 0) { $ret 0; } $else $if (a == 1) { $ret 1; } $else $if (a == 2) { $ret 2; }
    $else $if (a == 3) { $ret 3; } $else $if (a == 4) { $ret 4; } $else $if (a == 5) { $ret 5; }
    $else { $ret 9; }
    $ret 0;
}
EOF

rej r_block_var_after_block 001 3 "unknown name" <<'EOF'
$fn:"main"() -> int64 {
    $if (1) { $var: int64 t <- 1; }
    $ret t;
}
EOF
rej r_block_shadow_outer 001 3 "redefinition of a parameter or local variable in the same function" <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 t <- 0;
    $if (1) { $var: int64 t <- 1; }
    $ret t;
}
EOF
rej r_block_shadow_param 001 2 "redefinition of a parameter or local variable in the same function" <<'EOF'
$fn:"main"(int64 t) -> int64 {
    $while (0) { $var: int64 t <- 1; }
    $ret t;
}
EOF
rej r_block_inner_var_nested_use 001 4 "unknown name" <<'EOF'
$fn:"main"() -> int64 {
    $while (0) {
        $if (1) { $var: int64 t <- 1; }
        t <- 2;
    }
    $ret 0;
}
EOF
rej r_call_local_not_function 001 2 "called name is not a function" <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 x <- 1; $ret x(1);
}
EOF
rej r_call_buf_not_function 001 2 "called name is not a function" <<'EOF'
$buf[uint8:8] b;
$fn:"main"() -> int64 { $ret b(1); }
EOF
rej r_undefined_function_line_of_call 004 3 "function nosuch is not defined" <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 a <- 1;
    $ret a + nosuch(a);
}
EOF
rej r_unknown_name_line_of_name 001 2 "unknown name" <<'EOF'
$fn:"main"() -> int64 {
    $ret foo



    + 1;
}
EOF
rej r_fn_then_struct_same_name 001 2 "name is already declared" <<'EOF'
$fn:"S"() { }
$struct: S { }
EOF
rej r_struct_then_fn_same_name 001 2 "function name is already declared as something else" <<'EOF'
$struct: S { }
$fn:"S"() { }
EOF
rej r_buf_then_fn_same_name 001 2 "function name is already declared as something else" <<'EOF'
$buf[uint8:8] thing;
$fn:"thing"() { }
EOF
rej r_fn_then_buf_same_name 001 2 "name is already declared" <<'EOF'
$fn:"thing"() { }
$buf[uint8:8] thing;
EOF
rej r_struct_defined_twice_after_use 001 3 "name is already declared" <<'EOF'
$fn:"f"(S s) { }
$struct: S { int64 a; }
$struct: S { int64 b; }
EOF
rej r_struct_field_dup_prescan 001 2 "duplicate struct field" <<'EOF'
$struct: S { int64 a;
    int64 a; }
$fn:"f"(S s) { }
EOF
rej r_struct_field_bad_type_after_use 001 2 "unknown type name" <<'EOF'
$struct: S { int64 a;
    Nosuch b; }
$fn:"f"(S s) -> int64 { $ret s.b; }
EOF
rej r_unsupported_type_after_prescan 001 3 "unsupported Language-1 type: int32" <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 a <- 0;
    $var: int32 b <- 0;
    $ret 0;
}
EOF


# ---- re-review items R1, R6, R7
acc a_struct_pointer_difference <<'EOF'
$struct: N { int64 v; }
$buf[uint8:256] bb;
$fn:"main"() -> int64 {
    $var: N a <- bb + 16;
    $var: N b <- bb + 48;
    $var: ptr p <- bb;
    $ret ((a - b) < 0) + ((a - b) // 8) + ((p - b) < 0) + ((a - p) > 0);
}
EOF
acc a_buf_used_before_declaration <<'EOF'
$fn:"main"() -> int64 {
    store_u8(late, 7);
    store_i64(late2 + 8, 9);
    $ret load_u8(late) + load_i64(late2 + 8);
}
$buf[uint8:3] late;
$buf[uint8:64] late2;
EOF
acc a_buf_used_before_declaration_between_fns <<'EOF'
$fn:"a"() -> int64 { $ret load_u8(mid); }
$buf[uint8:8] mid;
$fn:"main"() -> int64 { $ret a() + load_u8(tail); }
$buf[uint8:8] tail;
EOF
rej r_reserved_struct_int_sixty_four 001 1 "name is a reserved type name" <<'EOF'
$struct: int64 { }
EOF
rej r_reserved_struct_void 001 1 "name is a reserved type name" <<'EOF'
$struct: void { int64 a; }
EOF
rej r_reserved_struct_ptr 001 1 "name is a reserved type name" <<'EOF'
$struct: ptr { }
EOF
rej r_reserved_buf_ptr 001 1 "name is a reserved type name" <<'EOF'
$buf[uint8:8] ptr;
EOF
rej r_reserved_buf_bool 001 1 "name is a reserved type name" <<'EOF'
$buf[uint8:8] bool;
EOF
rej r_reserved_buf_uint_eight 001 2 "name is a reserved type name" <<'EOF'
$fn:"main"() { }
$buf[uint8:8] uint8;
EOF
rej r_reserved_fn_int_sixty_four 001 1 "name is a reserved type name" <<'EOF'
$fn:"int64"() { }
EOF
rej r_reserved_fn_uint_sixty_four 001 1 "name is a reserved type name" <<'EOF'
$fn:"uint64"(int64 a) -> int64 { $ret a; }
EOF
rej r_reserved_fn_bool 001 1 "name is a reserved type name" <<'EOF'
$fn:"bool"() { }
EOF
rej r_reserved_fn_void 001 1 "name is a reserved type name" <<'EOF'
$fn:"void"() { }
EOF
rej r_reserved_fn_uint_eight 001 1 "name is a reserved type name" <<'EOF'
$fn:"uint8"() { }
EOF
rej r_buf_dup_after_use 001 3 "name is already declared" <<'EOF'
$fn:"main"() -> int64 { store_u8(b, 1); $ret 0; }
$buf[uint8:8] b;
$buf[uint8:8] b;
EOF
rej r_buf_size_zero_after_use 001 2 "buffer size must be at least 1" <<'EOF'
$fn:"main"() -> int64 { $ret 0; }
$buf[uint8:0] b;
EOF

# ================================================================ reject: other tags (limits / unresolved symbols)
rej r_four_undefined_function 004 1 "function nosuch is not defined" <<'EOF'
$fn:"main"() -> int64 { $ret nosuch(1); }
EOF
rej r_four_main_missing 004 2 "function main is not defined" <<'EOF'
$fn:"f"() -> int64 { $ret 0; }
EOF
{
  printf '$fn:"main"() -> int64 {\n'
  i=0; while [ $i -lt 65 ]; do printf '$while (0) {\n'; i=$((i + 1)); done
  i=0; while [ $i -lt 65 ]; do printf '}\n'; i=$((i + 1)); done
  printf '$ret 0;\n}\n'
} > r_two_loop_depth_sixty_five.vtra
printf '[ERR_BOOT_002] loops nested deeper than 64 levels (r_two_loop_depth_sixty_five.vtra:66)\n' > r_two_loop_depth_sixty_five.err
{
  printf '$fn:"main"() -> int64 {\n'
  i=0; while [ $i -lt 64 ]; do printf '$while (0) {\n'; i=$((i + 1)); done
  i=0; while [ $i -lt 64 ]; do printf '}\n'; i=$((i + 1)); done
  printf '$ret 0;\n}\n'
} > a_loop_depth_sixty_four.vtra
: > a_loop_depth_sixty_four.ok
rej r_two_buf_too_big 002 2 "total \$buf size exceeds 4 GiB" <<'EOF'
$buf[uint8:0xF0000000] a;
$buf[uint8:0x20000000] b;
EOF
rej r_two_buf_huge 002 1 "total \$buf size exceeds 4 GiB" <<'EOF'
$buf[uint8:0x100000000] a;
EOF
