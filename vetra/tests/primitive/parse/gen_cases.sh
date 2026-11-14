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
acc a-minimal <<'EOF'
$fn:"main"() -> int64 { $ret 0; }
EOF
acc a-main-argc-argv <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret argc;
}
EOF
acc a-struct-empty <<'EOF'
$struct: E { }
$fn:"main"() -> int64 { $ret 0; }
EOF
acc a-struct-fields <<'EOF'
$struct: P { int64 x; uint64 y; uint8 z; bool b; ptr p; }
$fn:"main"() -> int64 { $ret 0; }
EOF
acc a-struct-nested-type <<'EOF'
$struct: A { int64 v; }
$struct: B { A inner; ptr next; B self; }
$fn:"main"() -> int64 { $ret 0; }
EOF
acc a-buf <<'EOF'
$buf[uint8:16] b1;
$buf[uint8:0x20] b2;
$buf[uint8:0b101] b3;
$buf[uint8:1_000] b4;
$fn:"main"() -> int64 { $ret 0; }
EOF
acc a-fn-void <<'EOF'
$fn:"f"() { $ret; }
$fn:"g"() -> void { }
$fn:"main"() -> int64 { f(); g(); $ret 0; }
EOF
acc a-fn-six-params <<'EOF'
$fn:"f"(int64 a, uint64 b, uint8 c, bool d, ptr e, int64 f) -> int64 { $ret a; }
$fn:"main"() -> int64 { $ret f(1, 2, 3, true, 5, 6); }
EOF
acc a-var-all-types <<'EOF'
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
acc a-assign <<'EOF'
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
acc a-if <<'EOF'
$fn:"main"() -> int64 {
    $if (1) { $ret 1; }
    $ret 0;
}
EOF
acc a-if-else <<'EOF'
$fn:"main"() -> int64 {
    $if (1) { $ret 1; } $else { $ret 2; }
    $ret 0;
}
EOF
acc a-else-if-chain <<'EOF'
$fn:"main"(int64 n) -> int64 {
    $if (n == 0) { $ret 10; }
    $else $if (n == 1) { $ret 11; }
    $else $if (n == 2) { $ret 12; }
    $else { $ret 13; }
    $ret 0;
}
EOF
acc a-while <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 i <- 0;
    $while (i < 10) { i <- i + 1; }
    $ret i;
}
EOF
acc a-break-continue <<'EOF'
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
acc a-nested-loops <<'EOF'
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
acc a-ret-void <<'EOF'
$fn:"f"(int64 x) -> void { $if (x) { $ret; } }
$fn:"main"() -> int64 { f(1); $ret 0; }
EOF
acc a-expr-stmt <<'EOF'
$fn:"f"() -> int64 { $ret 1; }
$fn:"main"() -> int64 { f(); 1 + 2; (3); $ret 0; }
EOF
acc a-all-binops <<'EOF'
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
acc a-unary <<'EOF'
$fn:"main"(int64 a) -> int64 { $ret - - a + ~a + !a + -(~(!a)); }
EOF
acc a-parens-precedence <<'EOF'
$fn:"main"(int64 a, int64 b, int64 c) -> int64 {
    $ret ((a + b) * c) - (a // (b + 1)) + (a % (c + 1));
}
EOF
acc a-literals <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 a <- 0xFF + 0b11 + 1_0 + 0x7FFFFFFFFFFFFFFF + 0xFFFFFFFFFFFFFFFF;
    $var: bool t <- true;
    $var: bool f <- false;
    $var: ptr s <- "str\n\t\"\\\0\x41";
    $ret a;
}
EOF
acc a-intrinsics <<'EOF'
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
acc a-sys-all <<'EOF'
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
acc a-forward-call <<'EOF'
$fn:"main"() -> int64 { $ret later(1, 2); }
$fn:"later"(int64 a, int64 b) -> int64 { $ret a + b; }
EOF
acc a-recursion <<'EOF'
$fn:"f"(int64 n) -> int64 { $if (n == 0) { $ret 0; } $ret f(n - 1); }
$fn:"main"() -> int64 { $ret f(3); }
EOF
acc a-mutual-recursion <<'EOF'
$fn:"even"(int64 n) -> int64 { $if (n == 0) { $ret 1; } $ret odd(n - 1); }
$fn:"odd"(int64 n) -> int64 { $if (n == 0) { $ret 0; } $ret even(n - 1); }
$fn:"main"() -> int64 { $ret even(10); }
EOF
acc a-comments <<'EOF'
# line comment
$fn:"main"() -> int64 { # trailing
    /? block
       comment ?/
    $ret /? inline ?/ 0;
}
EOF
acc a-struct-param-field-read <<'EOF'
$struct: P { int64 x; int64 y; }
$fn:"sum"(P p) -> int64 { $ret p.x + p.y; }
$fn:"main"() -> int64 { $var: P p <- 0; $ret sum(p); }
EOF
acc a-buf-as-pointer <<'EOF'
$buf[uint8:8] b;
$fn:"f"(ptr p) -> int64 { $ret load_u8(p); }
$fn:"main"() -> int64 { $ret f(b) + f(b + 1); }
EOF
acc a-eq-chain-ok <<'EOF'
$fn:"main"(int64 a, int64 b, int64 c) -> int64 { $ret a == b == c; }
EOF
acc a-rel-parenthesized <<'EOF'
$fn:"main"(int64 a, int64 b, int64 c) -> int64 { $ret (a < b) < c; }
EOF
acc a-shift-rel-mix <<'EOF'
$fn:"main"(int64 a, int64 b) -> int64 { $ret a <&s 1 < b >&s 2; }
EOF
acc a-ret-in-while <<'EOF'
$fn:"main"() -> int64 {
    $while (1) { $ret 3; }
    $ret 0;
}
EOF
acc a-logical-nested <<'EOF'
$fn:"main"(int64 a, int64 b, int64 c) -> int64 { $ret a && b || c && !a || (b || c) && a; }
EOF
acc a-semicolon-heavy-main-void-fns <<'EOF'
$fn:"a"() { }
$fn:"b"() { a(); a(); }
$fn:"main"() -> int64 { b(); $ret 0; }
EOF
acc a-var-in-loop-body <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 i <- 0;
    $while (i < 3) { $var: int64 t <- i * 2; i <- i + t + 1; }
    $ret i;
}
EOF
acc a-param-assign <<'EOF'
$fn:"f"(int64 n) -> int64 { n <- n + 1; $ret n; }
$fn:"main"() -> int64 { $ret f(1); }
EOF
acc a-global-shadow-by-local <<'EOF'
$buf[uint8:8] b;
$fn:"main"() -> int64 { $var: int64 b <- 1; $ret b; }
EOF
acc a-deep-loops <<'EOF'
$fn:"main"() -> int64 {
    $while (0) { $while (0) { $while (0) { $while (0) { $break; } } } }
    $ret 0;
}
EOF

# ================================================================ reject: ERR_BOOT_001 grammar / semantic errors
rej r-rel-chain 001 2 "comparison operators cannot be chained" <<'EOF'
$fn:"main"(int64 a, int64 b, int64 c) -> int64 {
    $ret a < b < c;
}
EOF
rej r-rel-chain-mixed 001 2 "comparison operators cannot be chained" <<'EOF'
$fn:"main"(int64 a, int64 b, int64 c) -> int64 {
    $ret a <= b > c;
}
EOF
rej r-rel-chain-after-add 001 2 "comparison operators cannot be chained" <<'EOF'
$fn:"main"(int64 a, int64 b, int64 c) -> int64 {
    $ret a + 1 < b * 2 >= c;
}
EOF
rej r-slash-operator 001 2 "'/' is not an operator in Vetra-0; use // for floor division" <<'EOF'
$fn:"main"(int64 a) -> int64 {
    $ret a / 2;
}
EOF
rej r-shl-operator 001 2 "expected an expression" <<'EOF'
$fn:"main"(int64 a) -> int64 {
    $ret a << 2;
}
EOF
rej r-shr-operator 001 2 "expected an expression" <<'EOF'
$fn:"main"(int64 a) -> int64 {
    $ret a >> 2;
}
EOF
rej r-eq-assign 001 3 "'=' is not an operator in Vetra-0; use <- to assign and == to compare" <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 a <- 1;
    a = 2;
    $ret a;
}
EOF
rej r-unknown-name-expr 001 2 "unknown name" <<'EOF'
$fn:"main"() -> int64 {
    $ret nosuch;
}
EOF
rej r-unknown-name-assign 001 2 "unknown name" <<'EOF'
$fn:"main"() -> int64 {
    nosuch <- 1;
    $ret 0;
}
EOF
rej r-use-before-decl 001 2 "unknown name" <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 a <- a + 1;
    $ret a;
}
EOF
rej r-local-out-of-function 001 5 "unknown name" <<'EOF'
$fn:"f"() -> int64 {
    $var: int64 secret <- 1;
    $ret secret;
}
$fn:"main"() -> int64 { $ret secret; }
EOF
rej r-arity-too-many 001 2 "wrong number of arguments in call" <<'EOF'
$fn:"f"(int64 a) -> int64 { $ret a; }
$fn:"main"() -> int64 { $ret f(1, 2); }
EOF
rej r-arity-too-few 001 2 "wrong number of arguments in call" <<'EOF'
$fn:"f"(int64 a, int64 b) -> int64 { $ret a; }
$fn:"main"() -> int64 { $ret f(1); }
EOF
rej r-arity-forward-vs-call 001 3 "wrong number of arguments in call" <<'EOF'
$fn:"main"() -> int64 {
    f(1);
    f(1, 2);
    $ret 0;
}
$fn:"f"(int64 a) -> void { }
EOF
rej r-arity-forward-vs-def 001 1 "wrong number of arguments in call" <<'EOF'
$fn:"main"() -> int64 { $ret f(1, 2); }
$fn:"f"(int64 a) -> int64 { $ret a; }
EOF
rej r-seven-args 001 3 "more than 6 call arguments" <<'EOF'
$fn:"f"(int64 a) -> int64 { $ret a; }
$fn:"main"() -> int64 {
    $ret f(1, 2, 3, 4, 5, 6, 7);
}
EOF
rej r-seven-params 001 1 "more than 6 parameters" <<'EOF'
$fn:"f"(int64 a, int64 b, int64 c, int64 d, int64 e, int64 f, int64 g) -> int64 { $ret a; }
$fn:"main"() -> int64 { $ret 0; }
EOF
rej r-unknown-type-var 001 2 "unknown type name" <<'EOF'
$fn:"main"() -> int64 {
    $var: Nosuch x <- 0;
    $ret 0;
}
EOF
rej r-unknown-type-param 001 1 "unknown type name" <<'EOF'
$fn:"f"(Nosuch x) -> int64 { $ret 0; }
EOF
rej r-unknown-type-ret 001 1 "unknown type name" <<'EOF'
$fn:"f"() -> Nosuch { }
EOF
rej r-type-float32 001 2 "unsupported Language-1 type: float32" <<'EOF'
$fn:"main"() -> int64 {
    $var: float32 x <- 0;
    $ret 0;
}
EOF
rej r-type-int32-field 001 1 "unsupported Language-1 type: int32" <<'EOF'
$struct: S { int32 v; }
EOF
rej r-type-generic 001 2 "unsupported Language-1 construct: generic type arguments" <<'EOF'
$fn:"main"() -> int64 {
    $var: Vec<int64> x <- 0;
    $ret 0;
}
EOF
rej r-void-var 001 2 "void is not a valid variable type" <<'EOF'
$fn:"main"() -> int64 {
    $var: void x <- 0;
    $ret 0;
}
EOF
rej r-void-param 001 1 "void is not a valid parameter type" <<'EOF'
$fn:"f"(void x) -> int64 { $ret 0; }
EOF
rej r-void-field 001 1 "void is not a valid field type" <<'EOF'
$struct: S { void v; }
EOF
rej r-redef-var 001 3 "redefinition of a parameter or local variable in the same function" <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 a <- 1;
    $var: int64 a <- 2;
    $ret a;
}
EOF
rej r-redef-var-param 001 2 "redefinition of a parameter or local variable in the same function" <<'EOF'
$fn:"f"(int64 a) -> int64 {
    $var: int64 a <- 2;
    $ret a;
}
EOF
rej r-redef-param 001 1 "redefinition of a parameter or local variable in the same function" <<'EOF'
$fn:"f"(int64 a, int64 a) -> int64 { $ret a; }
EOF
rej r-redef-function 001 2 "function is defined twice" <<'EOF'
$fn:"f"() -> int64 { $ret 1; }
$fn:"f"() -> int64 { $ret 2; }
$fn:"main"() -> int64 { $ret 0; }
EOF
rej r-redef-struct 001 2 "name is already declared" <<'EOF'
$struct: S { int64 a; }
$struct: S { int64 b; }
EOF
rej r-redef-buf 001 2 "name is already declared" <<'EOF'
$buf[uint8:8] b;
$buf[uint8:8] b;
EOF
rej r-redef-buf-as-struct 001 2 "name is already declared" <<'EOF'
$buf[uint8:8] S;
$struct: S { int64 a; }
EOF
rej r-fn-name-is-struct 001 2 "function name is already declared as something else" <<'EOF'
$struct: S { int64 a; }
$fn:"S"() -> int64 { $ret 0; }
EOF
rej r-missing-return-empty 001 1 "missing return at the end of a non-void function" <<'EOF'
$fn:"main"() -> int64 { }
EOF
rej r-missing-return-assign 001 4 "missing return at the end of a non-void function" <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 a <- 1;
    a <- 2;
}
EOF
rej r-missing-return-if-else 001 4 "missing return at the end of a non-void function" <<'EOF'
$fn:"main"(int64 a) -> int64 {
    $if (a) { $ret 1; } $else { $ret 2; }
    # both branches return, but only a final $ret counts (structural check)
}
EOF
rej r-missing-return-nested-ret 001 3 "missing return at the end of a non-void function" <<'EOF'
$fn:"main"(int64 a) -> int64 {
    $while (a) { $ret 1; }
}
EOF
rej r-break-outside 001 2 "\$break outside of a loop" <<'EOF'
$fn:"main"() -> int64 {
    $break;
    $ret 0;
}
EOF
rej r-continue-outside 001 2 "\$continue outside of a loop" <<'EOF'
$fn:"main"() -> int64 {
    $if (1) { $continue; }
    $ret 0;
}
EOF
rej r-break-after-loop 001 3 "\$break outside of a loop" <<'EOF'
$fn:"main"() -> int64 {
    $while (0) { }
    $break;
    $ret 0;
}
EOF
rej r-assign-literal 001 2 "the left side of <- must be a variable or a struct field" <<'EOF'
$fn:"main"() -> int64 {
    1 <- 2;
    $ret 0;
}
EOF
rej r-assign-call 001 3 "the left side of <- must be a variable or a struct field" <<'EOF'
$fn:"f"() -> int64 { $ret 0; }
$fn:"main"() -> int64 {
    f() <- 2;
    $ret 0;
}
EOF
rej r-assign-buf 001 3 "the left side of <- must be a variable or a struct field" <<'EOF'
$buf[uint8:8] b;
$fn:"main"() -> int64 {
    b <- 2;
    $ret 0;
}
EOF
rej r-assign-function 001 3 "the left side of <- must be a variable or a struct field" <<'EOF'
$fn:"f"() -> int64 { $ret 0; }
$fn:"main"() -> int64 {
    f <- 2;
    $ret 0;
}
EOF
rej r-assign-expr-lhs 001 3 "the left side of <- must be a variable or a struct field" <<'EOF'
$fn:"main"(int64 a) -> int64 {
    $var: int64 b <- 1;
    a + b <- 2;
    $ret 0;
}
EOF
rej r-field-unknown-read 001 3 "unknown struct field" <<'EOF'
$struct: S { int64 a; }
$fn:"main"(S s) -> int64 {
    $ret s.nosuch;
}
EOF
rej r-field-unknown-assign 001 3 "unknown struct field" <<'EOF'
$struct: S { int64 a; }
$fn:"main"(S s) -> int64 {
    s.nosuch <- 1;
    $ret 0;
}
EOF
rej r-field-on-int 001 2 "field access on a value that is not a struct" <<'EOF'
$fn:"main"(int64 a) -> int64 {
    $ret a.x;
}
EOF
rej r-field-assign-on-int 001 2 "field assignment on a value that is not a struct" <<'EOF'
$fn:"main"(int64 a) -> int64 {
    a.x <- 1;
    $ret 0;
}
EOF
rej r-field-on-buf 001 3 "field access on a value that is not a struct" <<'EOF'
$buf[uint8:8] b;
$fn:"main"() -> int64 {
    $ret b.x;
}
EOF
rej r-field-duplicate 001 2 "duplicate struct field" <<'EOF'
$struct: S { int64 a;
    int64 a; }
EOF
rej r-dunder-ident 001 2 "dunder identifier (__x__) is not allowed in Vetra-0" <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 __x__ <- 1;
    $ret 0;
}
EOF
rej r-keyword-cls 001 1 "unknown \$-keyword" <<'EOF'
$cls: Foo { }
EOF
rej r-keyword-stmac 001 1 "unknown \$-keyword" <<'EOF'
$stmac: M { }
EOF
rej r-keyword-import 001 1 "unknown \$-keyword" <<'EOF'
$import: "x";
EOF
rej r-float-literal 001 2 "unsupported Language-1 construct: floating-point literal" <<'EOF'
$fn:"main"() -> int64 {
    $ret 1.5;
}
EOF
rej r-top-level-stmt 001 1 "expected a declaration (\$struct, \$buf or \$fn) at the top level" <<'EOF'
$var: int64 x <- 1;
EOF
rej r-top-level-ident 001 1 "expected a declaration (\$struct, \$buf or \$fn) at the top level" <<'EOF'
foo
EOF
rej r-missing-semicolon 001 3 "expected ';'" <<'EOF'
$fn:"main"() -> int64 {
    $ret 1
}
EOF
rej r-missing-semicolon-var 001 3 "expected ';'" <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 a <- 1
    $ret a;
}
EOF
rej r-missing-rbrace 001 3 "unexpected end of file inside a block (missing })" <<'EOF'
$fn:"main"() -> int64 {
    $ret 1;
EOF
rej r-missing-lparen-if 001 2 "expected '('" <<'EOF'
$fn:"main"() -> int64 {
    $if 1 { $ret 1; }
    $ret 0;
}
EOF
rej r-missing-rparen 001 2 "expected ')'" <<'EOF'
$fn:"main"() -> int64 {
    $ret (1 + 2;
}
EOF
rej r-missing-arrow-type 001 1 "expected identifier" <<'EOF'
$fn:"main"() -> { }
EOF
rej r-missing-fn-colon 001 1 "expected ':'" <<'EOF'
$fn "main"() { }
EOF
rej r-fn-name-not-string 001 1 "expected string literal" <<'EOF'
$fn:main() { }
EOF
rej r-var-no-init 001 2 "expected '<-'" <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 a;
    $ret 0;
}
EOF
rej r-var-no-colon 001 2 "expected ':'" <<'EOF'
$fn:"main"() -> int64 {
    $var int64 a <- 1;
    $ret 0;
}
EOF
rej r-stray-else 001 2 "\$else without a matching \$if" <<'EOF'
$fn:"main"() -> int64 {
    $else { }
    $ret 0;
}
EOF
rej r-else-bad 001 1 "expected { or \$if after \$else" <<'EOF'
$fn:"main"(int64 a) -> int64 { $if (a) { } $else $ret 1;
    $ret 0;
}
EOF
rej r-decl-in-function 001 2 "declarations are not allowed inside a function body" <<'EOF'
$fn:"main"() -> int64 {
    $fn:"inner"() { }
    $ret 0;
}
EOF
rej r-struct-in-function 001 2 "declarations are not allowed inside a function body" <<'EOF'
$fn:"main"() -> int64 {
    $struct: S { }
    $ret 0;
}
EOF
rej r-bare-block 001 2 "a bare block is not a statement" <<'EOF'
$fn:"main"() -> int64 {
    { }
    $ret 0;
}
EOF
rej r-ret-value-in-void 001 1 "a void function cannot return a value" <<'EOF'
$fn:"f"() { $ret 1; }
EOF
rej r-ret-no-value 001 1 "a non-void function must return a value" <<'EOF'
$fn:"f"() -> int64 { $ret; }
EOF
rej r-empty-expr 001 2 "expected an expression" <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 a <- ;
    $ret 0;
}
EOF
rej r-trailing-comma-arg 001 2 "expected an expression" <<'EOF'
$fn:"f"(int64 a) -> int64 { $ret a; }
$fn:"main"() -> int64 { $ret f(1,); }
EOF
rej r-keyword-in-expr 001 2 "expected an expression" <<'EOF'
$fn:"main"() -> int64 {
    $ret $if;
}
EOF
rej r-call-non-function 001 3 "called name is not a function" <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 x <- 1;
    $ret x(1);
}
EOF
rej r-function-as-value 001 2 "a function name is not a value (call it with arguments)" <<'EOF'
$fn:"f"() -> int64 { $ret 0; }
$fn:"main"() -> int64 { $ret f; }
EOF
rej r-struct-as-value 001 2 "a struct name is not a value" <<'EOF'
$struct: S { int64 a; }
$fn:"main"() -> int64 { $ret S; }
EOF
rej r-buf-elem-type 001 1 "buffer element type must be uint8" <<'EOF'
$buf[int64:8] b;
EOF
rej r-buf-size-zero 001 1 "buffer size must be at least 1" <<'EOF'
$buf[uint8:0] b;
EOF
rej r-buf-size-ident 001 1 "expected integer literal" <<'EOF'
$buf[uint8:n] b;
EOF
rej r-buf-no-semicolon 001 2 "expected ';'" <<'EOF'
$buf[uint8:8] b
$fn:"main"() { }
EOF
rej r-fn-reserved-name 001 1 "function name is reserved for an intrinsic" <<'EOF'
$fn:"load_u8"(ptr p) -> int64 { $ret 0; }
EOF
rej r-fn-invalid-name-empty 001 1 "function name is not a valid identifier" <<'EOF'
$fn:""() { }
EOF
rej r-fn-invalid-name-chars 001 1 "function name is not a valid identifier" <<'EOF'
$fn:"a b"() { }
EOF
rej r-fn-invalid-name-digit 001 1 "function name is not a valid identifier" <<'EOF'
$fn:"1a"() { }
EOF
rej r-fn-invalid-name-dunder 001 1 "function name is not a valid identifier" <<'EOF'
$fn:"__init__"() { }
EOF
rej r-intrinsic-arity-load 001 2 "wrong number of arguments for an intrinsic" <<'EOF'
$fn:"main"() -> int64 {
    $ret load_u8(1, 2);
}
EOF
rej r-intrinsic-arity-store 001 2 "wrong number of arguments for an intrinsic" <<'EOF'
$fn:"main"() -> int64 {
    store_u8(1);
    $ret 0;
}
EOF
rej r-intrinsic-arity-store-three 001 2 "wrong number of arguments for an intrinsic" <<'EOF'
$fn:"main"() -> int64 {
    store_i64(1, 2, 3);
    $ret 0;
}
EOF
rej r-sys-arity-write 001 2 "wrong number of arguments for an intrinsic" <<'EOF'
$fn:"main"() -> int64 {
    $ret $sys_write(1, 2);
}
EOF
rej r-sys-arity-exit 001 2 "wrong number of arguments for an intrinsic" <<'EOF'
$fn:"main"() -> int64 {
    $sys_exit();
    $ret 0;
}
EOF
rej r-addr-of-literal 001 2 "addr_of needs the name of a local variable or parameter" <<'EOF'
$fn:"main"() -> int64 {
    $ret addr_of(1);
}
EOF
rej r-addr-of-buf 001 3 "addr_of needs the name of a local variable or parameter" <<'EOF'
$buf[uint8:8] b;
$fn:"main"() -> int64 {
    $ret addr_of(b);
}
EOF
rej r-lex-bad-int 001 2 "malformed integer literal" <<'EOF'
$fn:"main"() -> int64 {
    $ret 12ab;
}
EOF
rej r-lex-int-overflow 001 2 "integer literal does not fit in 64 bits" <<'EOF'
$fn:"main"() -> int64 {
    $ret 0x1FFFFFFFFFFFFFFFF;
}
EOF
rej r-lex-unterminated-string 001 2 "newline in string literal" <<'EOF'
$fn:"main"() -> int64 {
    $ret "abc;
}
EOF
rej r-lex-block-comment 001 2 "unterminated block comment" <<'EOF'
$fn:"main"() -> int64 {
    /? never closed
}
EOF
rej r-line-after-comments 001 6 "unknown name" <<'EOF'
# one
/? two
three ?/
$fn:"main"() -> int64 {
    # five
    $ret nosuch;
}
EOF


# ---- block scoping, declaration pre-scan, typing rules (review items D01-D12)
acc a-block-sibling-reuse <<'EOF'
$fn:"main"() -> int64 {
    $if (1) { $var: int64 t <- 1; }
    $if (1) { $var: int64 t <- 2; }
    $while (0) { $var: int64 t <- 3; }
    $ret 0;
}
EOF
acc a-block-outer-after-inner-closed <<'EOF'
$fn:"main"() -> int64 {
    $if (1) { $var: int64 t <- 1; }
    $var: int64 t <- 5;
    $ret t;
}
EOF
acc a-struct-use-before-definition <<'EOF'
$fn:"f"(S s) -> int64 { $ret s.v; }
$struct: S { int64 v; T next; }
$struct: T { S back; int64 w; }
$fn:"main"() -> int64 { $var: S s <- 0; $var: T t <- s.next; $ret f(s) + t.w; }
EOF
acc a-struct-mutually-recursive <<'EOF'
$struct: A { B b; int64 x; }
$struct: B { A a; int64 y; }
$fn:"main"() -> int64 { $ret 0; }
EOF
acc a-forward-call-types <<'EOF'
$fn:"main"() -> int64 { $var: uint64 r <- later(1, 2); $ret r > 5; }
$fn:"later"(int64 a, int64 b) -> uint64 { $ret 0x9000000000000000; }
EOF
acc a-local-named-like-function <<'EOF'
$fn:"main"() -> int64 { $var: int64 f <- 3; $ret f(); }
$fn:"f"() -> int64 { $ret 7; }
EOF
acc a-ptr-difference <<'EOF'
$fn:"main"(ptr p, ptr q) -> int64 { $ret (p - q) < 0; }
EOF
acc a-literal-adoption <<'EOF'
$fn:"main"(uint64 big) -> int64 { $ret (5 < big) + (7 // big) + (big >&s 1) + (1 + 2 < big); }
EOF
acc a-void-main-expression-statement <<'EOF'
$fn:"main"() { 77 + 1; }
EOF
acc a-narrowing <<'EOF'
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
acc a-long-else-if-chain <<'EOF'
$fn:"main"(int64 a) -> int64 {
    $if (a == 0) { $ret 0; } $else $if (a == 1) { $ret 1; } $else $if (a == 2) { $ret 2; }
    $else $if (a == 3) { $ret 3; } $else $if (a == 4) { $ret 4; } $else $if (a == 5) { $ret 5; }
    $else { $ret 9; }
    $ret 0;
}
EOF

rej r-block-var-after-block 001 3 "unknown name" <<'EOF'
$fn:"main"() -> int64 {
    $if (1) { $var: int64 t <- 1; }
    $ret t;
}
EOF
rej r-block-shadow-outer 001 3 "redefinition of a parameter or local variable in the same function" <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 t <- 0;
    $if (1) { $var: int64 t <- 1; }
    $ret t;
}
EOF
rej r-block-shadow-param 001 2 "redefinition of a parameter or local variable in the same function" <<'EOF'
$fn:"main"(int64 t) -> int64 {
    $while (0) { $var: int64 t <- 1; }
    $ret t;
}
EOF
rej r-block-inner-var-nested-use 001 4 "unknown name" <<'EOF'
$fn:"main"() -> int64 {
    $while (0) {
        $if (1) { $var: int64 t <- 1; }
        t <- 2;
    }
    $ret 0;
}
EOF
rej r-call-local-not-function 001 2 "called name is not a function" <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 x <- 1; $ret x(1);
}
EOF
rej r-call-buf-not-function 001 2 "called name is not a function" <<'EOF'
$buf[uint8:8] b;
$fn:"main"() -> int64 { $ret b(1); }
EOF
rej r-undefined-function-line-of-call 004 3 "function nosuch is not defined" <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 a <- 1;
    $ret a + nosuch(a);
}
EOF
rej r-unknown-name-line-of-name 001 2 "unknown name" <<'EOF'
$fn:"main"() -> int64 {
    $ret foo



    + 1;
}
EOF
rej r-fn-then-struct-same-name 001 2 "name is already declared" <<'EOF'
$fn:"S"() { }
$struct: S { }
EOF
rej r-struct-then-fn-same-name 001 2 "function name is already declared as something else" <<'EOF'
$struct: S { }
$fn:"S"() { }
EOF
rej r-buf-then-fn-same-name 001 2 "function name is already declared as something else" <<'EOF'
$buf[uint8:8] thing;
$fn:"thing"() { }
EOF
rej r-fn-then-buf-same-name 001 2 "name is already declared" <<'EOF'
$fn:"thing"() { }
$buf[uint8:8] thing;
EOF
rej r-struct-defined-twice-after-use 001 3 "name is already declared" <<'EOF'
$fn:"f"(S s) { }
$struct: S { int64 a; }
$struct: S { int64 b; }
EOF
rej r-struct-field-dup-prescan 001 2 "duplicate struct field" <<'EOF'
$struct: S { int64 a;
    int64 a; }
$fn:"f"(S s) { }
EOF
rej r-struct-field-bad-type-after-use 001 2 "unknown type name" <<'EOF'
$struct: S { int64 a;
    Nosuch b; }
$fn:"f"(S s) -> int64 { $ret s.b; }
EOF
rej r-unsupported-type-after-prescan 001 3 "unsupported Language-1 type: int32" <<'EOF'
$fn:"main"() -> int64 {
    $var: int64 a <- 0;
    $var: int32 b <- 0;
    $ret 0;
}
EOF


# ---- re-review items R1, R6, R7
acc a-struct-pointer-difference <<'EOF'
$struct: N { int64 v; }
$buf[uint8:256] bb;
$fn:"main"() -> int64 {
    $var: N a <- bb + 16;
    $var: N b <- bb + 48;
    $var: ptr p <- bb;
    $ret ((a - b) < 0) + ((a - b) // 8) + ((p - b) < 0) + ((a - p) > 0);
}
EOF
acc a-buf-used-before-declaration <<'EOF'
$fn:"main"() -> int64 {
    store_u8(late, 7);
    store_i64(late2 + 8, 9);
    $ret load_u8(late) + load_i64(late2 + 8);
}
$buf[uint8:3] late;
$buf[uint8:64] late2;
EOF
acc a-buf-used-before-declaration-between-fns <<'EOF'
$fn:"a"() -> int64 { $ret load_u8(mid); }
$buf[uint8:8] mid;
$fn:"main"() -> int64 { $ret a() + load_u8(tail); }
$buf[uint8:8] tail;
EOF
rej r-reserved-struct-int64 001 1 "name is a reserved type name" <<'EOF'
$struct: int64 { }
EOF
rej r-reserved-struct-void 001 1 "name is a reserved type name" <<'EOF'
$struct: void { int64 a; }
EOF
rej r-reserved-struct-ptr 001 1 "name is a reserved type name" <<'EOF'
$struct: ptr { }
EOF
rej r-reserved-buf-ptr 001 1 "name is a reserved type name" <<'EOF'
$buf[uint8:8] ptr;
EOF
rej r-reserved-buf-bool 001 1 "name is a reserved type name" <<'EOF'
$buf[uint8:8] bool;
EOF
rej r-reserved-buf-uint8 001 2 "name is a reserved type name" <<'EOF'
$fn:"main"() { }
$buf[uint8:8] uint8;
EOF
rej r-reserved-fn-int64 001 1 "name is a reserved type name" <<'EOF'
$fn:"int64"() { }
EOF
rej r-reserved-fn-uint64 001 1 "name is a reserved type name" <<'EOF'
$fn:"uint64"(int64 a) -> int64 { $ret a; }
EOF
rej r-reserved-fn-bool 001 1 "name is a reserved type name" <<'EOF'
$fn:"bool"() { }
EOF
rej r-reserved-fn-void 001 1 "name is a reserved type name" <<'EOF'
$fn:"void"() { }
EOF
rej r-reserved-fn-uint8 001 1 "name is a reserved type name" <<'EOF'
$fn:"uint8"() { }
EOF
rej r-buf-dup-after-use 001 3 "name is already declared" <<'EOF'
$fn:"main"() -> int64 { store_u8(b, 1); $ret 0; }
$buf[uint8:8] b;
$buf[uint8:8] b;
EOF
rej r-buf-size-zero-after-use 001 2 "buffer size must be at least 1" <<'EOF'
$fn:"main"() -> int64 { $ret 0; }
$buf[uint8:0] b;
EOF

# ================================================================ reject: other tags (limits / unresolved symbols)
rej r4-undefined-function 004 1 "function nosuch is not defined" <<'EOF'
$fn:"main"() -> int64 { $ret nosuch(1); }
EOF
rej r4-main-missing 004 2 "function main is not defined" <<'EOF'
$fn:"f"() -> int64 { $ret 0; }
EOF
{
  printf '$fn:"main"() -> int64 {\n'
  i=0; while [ $i -lt 65 ]; do printf '$while (0) {\n'; i=$((i + 1)); done
  i=0; while [ $i -lt 65 ]; do printf '}\n'; i=$((i + 1)); done
  printf '$ret 0;\n}\n'
} > r2-loop-depth-65.vtra
printf '[ERR_BOOT_002] loops nested deeper than 64 levels (r2-loop-depth-65.vtra:66)\n' > r2-loop-depth-65.err
{
  printf '$fn:"main"() -> int64 {\n'
  i=0; while [ $i -lt 64 ]; do printf '$while (0) {\n'; i=$((i + 1)); done
  i=0; while [ $i -lt 64 ]; do printf '}\n'; i=$((i + 1)); done
  printf '$ret 0;\n}\n'
} > a-loop-depth-64.vtra
: > a-loop-depth-64.ok
rej r2-buf-too-big 002 2 "total \$buf size exceeds 4 GiB" <<'EOF'
$buf[uint8:0xF0000000] a;
$buf[uint8:0x20000000] b;
EOF
rej r2-buf-huge 002 1 "total \$buf size exceeds 4 GiB" <<'EOF'
$buf[uint8:0x100000000] a;
EOF
