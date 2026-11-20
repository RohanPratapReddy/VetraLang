#!/bin/sh
# gen_cases.sh : (re)creates disasm/*.vtra with the expected exit status (NAME.rc) and stdout (NAME.out, optional).
# Run it only to REGENERATE the cases (`sh gen_cases.sh [OUTDIR]`, default: this directory); run.sh never calls it.
# The expected values are literal numbers taken from independent models of each program (gcd, fibonacci, factorial,
# collatz, sieve, ackermann, modular power, FNV-1a 64, ...), never computed by the compiler under test.
# The disassembly goldens NAME.asm are produced by `UPDATE=1 sh run.sh` from objdump of the emitted text and then
# REVIEWED by hand (see run.sh header).  Exit statuses are stored modulo 256, one number per line.
set -eu
D=$(cd "$(dirname "$0")" && pwd)
OUT=${1:-$D}

# prog NAME RC [STDOUT_FORMAT] : the program text is read from standard input
prog() {
    cat > "$OUT/$1.vtra"
    printf '%s\n' "$2" > "$OUT/$1.rc"
    if [ $# -gt 2 ]; then printf "$3" > "$OUT/$1.out"; fi
}

prog d_ret_forty_two 42 <<'PROGRAM_END'
$fn:"main"() -> int64 { $ret 42; }
PROGRAM_END
prog d_gcd 22 <<'PROGRAM_END'
$fn:"gcd"(int64 a, int64 b) -> int64 {
    $while (b != 0) {
        $var: int64 t <- a % b;
        a <- b;
        b <- t;
    }
    $ret a;
}
$fn:"main"() -> int64 { $ret gcd(1071, 462) + gcd(17, 5); }
PROGRAM_END
prog d_fib_recursive 144 <<'PROGRAM_END'
$fn:"fib"(int64 n) -> int64 {
    $if (n < 2) { $ret n; }
    $ret fib(n - 1) + fib(n - 2);
}
$fn:"main"() -> int64 { $ret fib(12); }
PROGRAM_END
prog d_fib_iterative 239 <<'PROGRAM_END'
$fn:"main"() -> int64 {
    $var: int64 a <- 0;
    $var: int64 b <- 1;
    $var: int64 i <- 0;
    $while (i < 20) {
        $var: int64 t <- a + b;
        a <- b;
        b <- t;
        i <- i + 1;
    }
    $ret a % 251;
}
PROGRAM_END
prog d_factorial 126 <<'PROGRAM_END'
$fn:"fact"(int64 n) -> int64 { $if (n <= 1) { $ret 1; } $ret n * fact(n - 1); }
$fn:"main"() -> int64 { $ret fact(10) // 28800; }
PROGRAM_END
prog d_collatz 111 <<'PROGRAM_END'
$fn:"main"() -> int64 {
    $var: int64 n <- 27;
    $var: int64 c <- 0;
    $while (n != 1) {
        $if (n % 2 == 0) { n <- n // 2; } $else { n <- 3 * n + 1; }
        c <- c + 1;
    }
    $ret c;
}
PROGRAM_END
prog d_nested_loops_sum 131 <<'PROGRAM_END'
$fn:"main"() -> int64 {
    $var: int64 i <- 0;
    $var: int64 s <- 0;
    $while (i < 10) {
        $var: int64 j <- 0;
        $while (j < 10) {
            $if (j > i) { $break; }
            s <- s + i * j;
            j <- j + 1;
        }
        i <- i + 1;
    }
    $ret s % 256;
}
PROGRAM_END
prog d_sieve_buf 84 <<'PROGRAM_END'
$buf[uint8:1024] flags;
$fn:"main"() -> int64 {
    $var: int64 i <- 2;
    $var: int64 count <- 0;
    $while (i <= 1000) {
        $if (load_u8(flags + i) == 0) {
            count <- count + 1;
            $var: int64 j <- i * i;
            $while (j <= 1000) { store_u8(flags + j, 1); j <- j + i; }
        }
        i <- i + 1;
    }
    $ret count // 2;
}
PROGRAM_END
prog d_strlen_literal 120 <<'PROGRAM_END'
$fn:"strlen"(ptr s) -> int64 {
    $var: int64 n <- 0;
    $while (load_u8(s + n) != 0) { n <- n + 1; }
    $ret n;
}
$fn:"main"() -> int64 { $ret strlen("hello, world") * 10 + strlen(""); }
PROGRAM_END
prog d_hello_write 0 'hello, world\n' <<'PROGRAM_END'
$fn:"main"() -> int64 {
    $sys_write(1, "hello, world\n", 13);
    $ret 0;
}
PROGRAM_END
prog d_write_from_buf 3 'Hi\n' <<'PROGRAM_END'
$buf[uint8:16] b;
$fn:"main"() -> int64 {
    store_u8(b, 72); store_u8(b + 1, 105); store_u8(b + 2, 10);
    $ret $sys_write(1, b, 3);
}
PROGRAM_END
prog d_ackermann 9 <<'PROGRAM_END'
$fn:"ack"(int64 m, int64 n) -> int64 {
    $if (m == 0) { $ret n + 1; }
    $if (n == 0) { $ret ack(m - 1, 1); }
    $ret ack(m - 1, ack(m, n - 1));
}
$fn:"main"() -> int64 { $ret ack(2, 3); }
PROGRAM_END
prog d_mutual_recursion 11 <<'PROGRAM_END'
$fn:"even"(int64 n) -> int64 { $if (n == 0) { $ret 1; } $ret odd(n - 1); }
$fn:"odd"(int64 n) -> int64 { $if (n == 0) { $ret 0; } $ret even(n - 1); }
$fn:"main"() -> int64 { $ret even(100) * 10 + odd(7); }
PROGRAM_END
prog d_power_mod 149 <<'PROGRAM_END'
$fn:"powmod"(int64 b, int64 e, int64 m) -> int64 {
    $var: int64 r <- 1;
    b <- b % m;
    $while (e > 0) {
        $if (e & 1) { r <- (r * b) % m; }
        b <- (b * b) % m;
        e <- e >&s 1;
    }
    $ret r;
}
$fn:"main"() -> int64 { $ret powmod(3, 200, 251); }
PROGRAM_END
prog d_isqrt 255 <<'PROGRAM_END'
$fn:"isqrt"(int64 n) -> int64 {
    $var: int64 x <- 0;
    $while ((x + 1) * (x + 1) <= n) { x <- x + 1; }
    $ret x;
}
$fn:"main"() -> int64 { $ret isqrt(65535); }
PROGRAM_END
prog d_popcount 66 <<'PROGRAM_END'
$fn:"pop"(uint64 x) -> int64 {
    $var: int64 c <- 0;
    $while (x != 0) { c <- c + (x & 1); x <- x >&s 1; }
    $ret c;
}
$fn:"main"() -> int64 { $ret pop(0xFFFFFFFFFFFFFFFF) + pop(0x8000000000000001) + pop(0); }
PROGRAM_END
prog d_bitops 30 <<'PROGRAM_END'
$fn:"main"() -> int64 {
    $var: int64 a <- 0xF0F0;
    $var: int64 b <- 0x0FF0;
    $var: int64 r <- (a & b) ^ (a | b) ^ ~a;
    $ret (r & 255) + (a ^ b) // 4096;
}
PROGRAM_END
prog d_shifts_signed_unsigned 15 <<'PROGRAM_END'
$fn:"main"() -> int64 {
    $var: int64 a <- -64;
    $var: uint64 u <- 0xFFFFFFFFFFFFFFC0;
    $var: int64 r <- 0;
    $if ((a >&s 3) == -8) { r <- r + 1; }
    $if ((u >&s 60) == 15) { r <- r + 2; }
    $if ((1 <&s 62) > 0) { r <- r + 4; }
    $if ((1 <&s 63) < 0) { r <- r + 8; }
    $ret r;
}
PROGRAM_END
prog d_compare_signed_unsigned 31 <<'PROGRAM_END'
$fn:"main"() -> int64 {
    $var: int64 s <- -1;
    $var: uint64 u <- 0xFFFFFFFFFFFFFFFF;
    $var: int64 r <- 0;
    $if (s < 0) { r <- r + 1; }
    $if (u > 0) { r <- r + 2; }
    $if (s == u) { r <- r + 4; }
    $if (!(s >= 0)) { r <- r + 8; }
    $if (u >= 1) { r <- r + 16; }
    $ret r;
}
PROGRAM_END
prog d_floor_div_table 0 <<'PROGRAM_END'
$fn:"chk"(int64 a, int64 b, int64 q, int64 r) -> int64 {
    $if (a // b != q) { $ret 1; }
    $if (a % b != r) { $ret 2; }
    $ret 0;
}
$fn:"main"() -> int64 {
    $var: int64 bad <- 0;
    bad <- bad + chk(7, 2, 3, 1);
    bad <- bad + chk(-7, 2, -4, 1);
    bad <- bad + chk(7, -2, -4, -1);
    bad <- bad + chk(-7, -2, 3, -1);
    bad <- bad + chk(6, 3, 2, 0);
    bad <- bad + chk(-6, 3, -2, 0);
    bad <- bad + chk(0, 5, 0, 0);
    bad <- bad + chk(-1, 5, -1, 4);
    $ret bad;
}
PROGRAM_END
prog d_short_circuit 14 <<'PROGRAM_END'
$buf[uint8:8] hit;
$fn:"touch"(int64 v) -> int64 { store_u8(hit, load_u8(hit) + 1); $ret v; }
$fn:"main"() -> int64 {
    $var: int64 r <- 0;
    $if (touch(0) && touch(1)) { r <- 100; }
    $if (touch(1) || touch(1)) { r <- r + 10; }
    $if (touch(0) || touch(0)) { r <- r + 50; }
    $ret r + load_u8(hit) * 100 // 100;
}
PROGRAM_END
prog d_six_args 147 <<'PROGRAM_END'
$fn:"f"(int64 a, int64 b, int64 c, int64 d, int64 e, int64 g) -> int64 {
    $ret a + b * 2 + c * 3 + d * 4 + e * 5 + g * 6;
}
$fn:"main"() -> int64 { $ret f(1, 2, 3, 4, 5, 6) + f(6, 5, 4, 3, 2, 1); }
PROGRAM_END
prog d_call_in_expression_pad 95 <<'PROGRAM_END'
$fn:"id"(int64 x) -> int64 { $ret x; }
$fn:"main"() -> int64 {
    $ret 1 + id(2) * (3 + id(4) * (5 + id(6)));
}
PROGRAM_END
prog d_struct_list 60 <<'PROGRAM_END'
$struct: Node { int64 val; ptr next; }
$buf[uint8:256] pool;
$fn:"mk"(int64 slot, int64 v, ptr nxt) -> ptr {
    $var: Node n <- pool + slot * 16;
    n.val <- v;
    n.next <- nxt;
    $ret n;
}
$fn:"main"() -> int64 {
    $var: Node a <- mk(0, 10, 0);
    $var: Node b <- mk(1, 20, a);
    $var: Node c <- mk(2, 30, b);
    $var: int64 s <- 0;
    $var: Node cur <- c;
    $while (cur != 0) { s <- s + cur.val; cur <- cur.next; }
    $ret s;
}
PROGRAM_END
prog d_bubble_sort 45 <<'PROGRAM_END'
$buf[uint8:16] a;
$fn:"main"() -> int64 {
    $var: int64 i <- 0;
    store_u8(a + 0, 9); store_u8(a + 1, 3); store_u8(a + 2, 7); store_u8(a + 3, 1); store_u8(a + 4, 8);
    store_u8(a + 5, 2); store_u8(a + 6, 6); store_u8(a + 7, 4); store_u8(a + 8, 5); store_u8(a + 9, 0);
    $while (i < 10) {
        $var: int64 j <- 0;
        $while (j < 9 - i) {
            $if (load_u8(a + j) > load_u8(a + j + 1)) {
                $var: int64 t <- load_u8(a + j);
                store_u8(a + j, load_u8(a + j + 1));
                store_u8(a + j + 1, t);
            }
            j <- j + 1;
        }
        i <- i + 1;
    }
    $ret load_u8(a) * 1 + load_u8(a + 1) * 2 + load_u8(a + 9) * 3 + load_u8(a + 4) * 4;
}
PROGRAM_END
prog d_itoa_print 7 '1234567\n' <<'PROGRAM_END'
$buf[uint8:32] out;
$fn:"utoa"(int64 v, ptr buf) -> int64 {
    $var: int64 n <- 0;
    $var: int64 t <- v;
    $if (v == 0) { store_u8(buf, 48); $ret 1; }
    $while (t > 0) { n <- n + 1; t <- t // 10; }
    $var: int64 i <- n;
    $while (v > 0) { i <- i - 1; store_u8(buf + i, 48 + v % 10); v <- v // 10; }
    $ret n;
}
$fn:"main"() -> int64 {
    $var: int64 n <- utoa(1234567, out);
    store_u8(out + n, 10);
    $sys_write(1, out, n + 1);
    $ret n;
}
PROGRAM_END
prog d_fnv_one_a 0 <<'PROGRAM_END'
$fn:"hash"(ptr buf, int64 n) -> int64 {
    $var: int64 h <- -3750763034362895579;
    $var: int64 i <- 0;
    $while (i < n) {
        $var: int64 b <- load_u8(buf + i);
        h <- (h ^ b) * 1099511628211;
        i <- i + 1;
    }
    $ret h;
}
$fn:"main"() -> int64 {
    $var: int64 h <- hash("a", 1);
    $if (h == -5808556873153909620) { $ret 0; }
    $ret 1;
}
PROGRAM_END
prog d_continue_skip 75 <<'PROGRAM_END'
$fn:"main"() -> int64 {
    $var: int64 i <- 0;
    $var: int64 s <- 0;
    $while (i < 20) {
        i <- i + 1;
        $if (i % 3 == 0) { $continue; }
        $if (i > 15) { $break; }
        s <- s + i;
    }
    $ret s;
}
PROGRAM_END
prog d_early_returns 51 <<'PROGRAM_END'
$fn:"classify"(int64 x) -> int64 {
    $if (x < 0) { $ret 1; }
    $else $if (x == 0) { $ret 2; }
    $else $if (x < 10) { $ret 3; }
    $else { $ret 4; }
    $ret 99;
}
$fn:"main"() -> int64 { $ret classify(-5) * 1000 // 1000 + classify(0) * 10 + classify(5) * 100 // 10 + classify(50) * 0; }
PROGRAM_END
prog d_void_fn_side_effect 42 <<'PROGRAM_END'
$buf[uint8:8] cell;
$fn:"bump"(int64 by) -> void { store_i64(cell, load_i64(cell) + by); }
$fn:"main"() -> int64 {
    bump(5); bump(7); bump(30);
    $ret load_i64(cell);
}
PROGRAM_END
prog d_addr_of_local 42 <<'PROGRAM_END'
$fn:"poke"(ptr p, int64 v) -> void { store_i64(p, v); }
$fn:"main"() -> int64 {
    $var: int64 x <- 1;
    poke(addr_of(x), 41);
    $ret x + 1;
}
PROGRAM_END
prog d_deep_expression 22 <<'PROGRAM_END'
$fn:"main"(int64 argc) -> int64 {
    $ret ((((1 + 2) * (3 + 4)) - ((5 - 6) * (7 - 8))) + (((9 // 2) % 3) * ((10 & 6) | (1 ^ 3)))) + argc - 1;
}
PROGRAM_END
prog d_large_frame 52 <<'PROGRAM_END'
$fn:"main"() -> int64 {
    $var: int64 a0 <- 1; $var: int64 a1 <- 2; $var: int64 a2 <- 3; $var: int64 a3 <- 4;
    $var: int64 a4 <- 5; $var: int64 a5 <- 6; $var: int64 a6 <- 7; $var: int64 a7 <- 8;
    $var: int64 a8 <- 9; $var: int64 a9 <- 10; $var: int64 a10 <- 11; $var: int64 a11 <- 12;
    $var: int64 a12 <- 13; $var: int64 a13 <- 14; $var: int64 a14 <- 15; $var: int64 a15 <- 16;
    $var: int64 a16 <- 17; $var: int64 a17 <- 18;
    $ret a0 + a15 + a16 + a17;
}
PROGRAM_END
prog d_exit_syscall 77 <<'PROGRAM_END'
$fn:"main"() -> int64 { $sys_exit(77); $ret 0; }
PROGRAM_END
prog d_open_read_close 16 <<'PROGRAM_END'
$buf[uint8:64] b;
$fn:"main"() -> int64 {
    $var: int64 fd <- $sys_open("/dev/zero", 0, 0);
    $if (fd < 0) { $ret 100; }
    $var: int64 n <- $sys_read(fd, b, 16);
    $sys_close(fd);
    $ret n + load_u8(b);
}
PROGRAM_END
prog d_mmap_store 42 <<'PROGRAM_END'
$fn:"main"() -> int64 {
    $var: ptr m <- $sys_mmap(8192);
    store_i64(m + 4096, 41);
    $ret load_i64(m + 4096) + 1;
}
PROGRAM_END
prog d_int_sixty_four_edge_arith 15 <<'PROGRAM_END'
$fn:"main"() -> int64 {
    $var: int64 mx <- 0x7FFFFFFFFFFFFFFF;
    $var: int64 mn <- mx + 1;
    $var: int64 r <- 0;
    $if (mn < 0) { r <- r + 1; }
    $if (mn - 1 == mx) { r <- r + 2; }
    $if (mn // 2 == -4611686018427387904) { r <- r + 4; }
    $if (mn % 3 == 1) { r <- r + 8; }
    $ret r;
}
PROGRAM_END
prog d_gcd_chain_forward 10 <<'PROGRAM_END'
$fn:"main"() -> int64 { $ret a(3); }
$fn:"a"(int64 x) -> int64 { $ret b(x + 1) + 1; }
$fn:"b"(int64 x) -> int64 { $ret c(x * 2) + 1; }
$fn:"c"(int64 x) -> int64 { $ret x; }
PROGRAM_END
prog d_ptr_difference 63 <<'PROGRAM_END'
$buf[uint8:64] bb;
$fn:"main"() -> int64 {
    $var: ptr p <- bb + 8;
    $var: ptr q <- bb + 24;
    $var: int64 r <- 0;
    $if ((p - q) < 0) { r <- r + 1; }
    $if ((q - p) > 0) { r <- r + 2; }
    $if (((p - q) >&s 1) == -8) { r <- r + 4; }
    $if ((p - q) // 2 == -8) { r <- r + 8; }
    $if (p < q) { r <- r + 16; }
    $if ((q - p) == 16) { r <- r + 32; }
    $ret r;
}
PROGRAM_END
prog d_literal_adoption 63 <<'PROGRAM_END'
$fn:"main"() -> int64 {
    $var: uint64 big <- 0x9000000000000000;
    $var: int64 r <- 0;
    $if (5 < big) { r <- r + 1; }
    $if (big > 5) { r <- r + 2; }
    $if (7 // big == 0) { r <- r + 4; }
    $if (big >&s 4 == 0x0900000000000000) { r <- r + 8; }
    $if (1 + 2 < big) { r <- r + 16; }
    $if (big % 10 == 4) { r <- r + 32; }
    $if (-1 < big) { r <- r + 64; }
    $ret r;
}
PROGRAM_END
prog d_forward_types_and_structs 10 <<'PROGRAM_END'
$buf[uint8:32] tmp;
$fn:"main"() -> int64 {
    $var: uint64 r <- later();
    $var: int64 k <- 0;
    $if (r > 5) { k <- 1; }
    $if (later() // 2 == 0x4800000000000000) { k <- k + 2; }
    $var: S s <- tmp;
    s.v <- 7;
    $ret k + get(s);
}
$fn:"get"(S s) -> int64 { $ret s.v; }
$struct: S { int64 v; T t; }
$struct: T { S s; int64 w; }
$fn:"later"() -> uint64 { $ret 0x9000000000000000; }
PROGRAM_END
prog d_void_main_returns_zero 0 <<'PROGRAM_END'
$fn:"main"() { 77 + 1; }
PROGRAM_END
prog d_void_ret_early 5 <<'PROGRAM_END'
$buf[uint8:8] cell;
$fn:"f"(int64 x) { $if (x) { store_i64(cell, 5); $ret; } store_i64(cell, 9); }
$fn:"main"() { f(1); f(0); f(1); $sys_exit(load_i64(cell)); }
PROGRAM_END
prog d_block_scope 101 <<'PROGRAM_END'
$fn:"main"() -> int64 {
    $var: int64 s <- 0;
    $if (1) { $var: int64 t <- 10; s <- s + t; }
    $if (1) { $var: int64 t <- 20; s <- s + t; }
    $while (s < 100) { $var: int64 t <- 5; s <- s + t; }
    $var: int64 t <- 1;
    $ret s + t;
}
PROGRAM_END
prog d_narrowing 255 <<'PROGRAM_END'
$struct: N { uint8 b; bool f; }
$buf[uint8:32] nb;
$fn:"inc"(uint8 x) -> uint8 { $ret x + 1; }
$fn:"tb"(int64 x) -> bool { $ret x; }
$fn:"main"() -> int64 {
    $var: uint8 b <- 255;
    b <- b + 1;
    $var: uint8 c <- 300;
    $var: uint8 d <- 0;
    d <- d - 1;
    $var: bool f <- 5;
    $var: N n <- nb;
    n.b <- 511;
    n.f <- 9;
    $var: int64 r <- 0;
    $if (b == 0) { r <- r + 1; }
    $if (c == 44) { r <- r + 2; }
    $if (d == 255) { r <- r + 4; }
    $if (f == true) { r <- r + 8; }
    $if (inc(255) == 0) { r <- r + 16; }
    $if (tb(9) == true) { r <- r + 32; }
    $if (n.b == 255) { r <- r + 64; }
    $if (n.f == 1) { r <- r + 128; }
    $ret r;
}
PROGRAM_END
prog d_bool_unary 15 <<'PROGRAM_END'
$fn:"main"() -> int64 {
    $var: bool t <- true;
    $var: uint8 u <- 3;
    $var: int64 r <- 0;
    $if (-t < 0) { r <- r + 1; }
    $if (~t == -2) { r <- r + 2; }
    $if (!t == false) { r <- r + 4; }
    $if (-u < 0) { r <- r + 8; }
    $ret r;
}
PROGRAM_END
prog d_local_shadows_function 7 <<'PROGRAM_END'
$fn:"main"() -> int64 { $var: int64 f <- 3; $ret f(); }
$fn:"f"() -> int64 { $ret 7; }
PROGRAM_END
prog d_else_if_chain_twenty 184 <<'PROGRAM_END'
$fn:"pick"(int64 a) -> int64 {
$if (a == 0) { $ret 1; } $else $if (a == 1) { $ret 4; } $else $if (a == 2) { $ret 7; } $else $if (a == 3) { $ret 10; } $else $if (a == 4) { $ret 13; } $else $if (a == 5) { $ret 16; } $else $if (a == 6) { $ret 19; } $else $if (a == 7) { $ret 22; } $else $if (a == 8) { $ret 25; } $else $if (a == 9) { $ret 28; } $else $if (a == 10) { $ret 31; } $else $if (a == 11) { $ret 34; } $else $if (a == 12) { $ret 37; } $else $if (a == 13) { $ret 40; } $else $if (a == 14) { $ret 43; } $else $if (a == 15) { $ret 46; } $else $if (a == 16) { $ret 49; } $else $if (a == 17) { $ret 52; } $else $if (a == 18) { $ret 55; } $else $if (a == 19) { $ret 58; } $else { $ret 99; }
    $ret 0;
}
$fn:"main"() -> int64 { $ret pick(0) + pick(7) + pick(19) + pick(20) + (pick(13) // 10); }
PROGRAM_END
prog d_struct_pointer_difference 31 <<'PROGRAM_END'
$struct: N { int64 v; }
$buf[uint8:256] bb;
$fn:"main"() -> int64 {
    $var: N a <- bb + 16;
    $var: N b <- bb + 48;
    $var: ptr p <- bb;
    $var: int64 r <- 0;
    $if ((a - b) < 0) { r <- r + 1; }
    $if ((a - b) // 8 == -4) { r <- r + 2; }
    $if ((p - b) < 0) { r <- r + 4; }
    $if ((a - p) > 0) { r <- r + 8; }
    $if (a < b) { r <- r + 16; }
    $ret r;
}
PROGRAM_END
prog d_buf_declared_after_use 63 <<'PROGRAM_END'
$fn:"put"(int64 v) -> void { store_u8(late, v); store_i64(late2 + 8, v * 2); }
$fn:"main"() -> int64 {
    put(21);
    $ret load_u8(late) + load_i64(late2 + 8);
}
$buf[uint8:3] late;
$buf[uint8:64] late2;
PROGRAM_END
