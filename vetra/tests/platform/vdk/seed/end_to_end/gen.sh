#!/bin/sh
# gen.sh : regenerates every end_to_end case (*.vtra, *.out, *.rc, optional *.in *.args *.dat *.err) in this directory.
# Expected results are derived INDEPENDENTLY of the compiler: hand-computed, or computed here with awk/shell/coreutils
# (exact 64-bit arithmetic comes from ../arith/u_sixty_four.awk). Run:  sh gen.sh   (from anywhere). Idempotent and deterministic.
# POSIX sh + awk + coreutils only. Library fragments (lib/*.vt) are spliced into programs at "#@lib <name>" lines, so
# every committed .vtra file is self-contained.
HERE=$(cd "$(dirname "$0")" && pwd)
cd "$HERE" || exit 1
U64=$HERE/../arith/u_sixty_four.awk
UAWK_P=${TMPDIR:-/tmp}/.uawk.$$
trap 'rm -f "$UAWK_P"' EXIT
# uawk <program text> : awk with the exact 64-bit library preloaded; stdin passes through
uawk() { printf "%s\n" "$1" > "$UAWK_P"; awk -f "$U64" -f "$UAWK_P"; }
rm -f ./*.vtra ./*.out ./*.rc ./*.in ./*.args ./*.dat ./*.err

# prog <name> : read a Vetra-0 program from stdin, expand #@lib lines
prog() {
    awk -v L="$HERE/lib" '/^#@lib /{ f = L "/" $2 ".vt"; while ((getline l < f) > 0) print l; close(f); next } { print }' > "$1.vtra"
}
# want <name> <rc> : read the expected stdout from stdin, record the exit status
want() { cat > "$1.out"; echo "$2" > "$1.rc"; }
# wantf <name> <rc> <fmt> [args] : expected stdout via printf
wantf() { n=$1; r=$2; shift 2; printf "$@" > "$n.out"; echo "$r" > "$n.rc"; }
# wanterr <name> : expected stderr from stdin
wanterr() { cat > "$1.err"; }
# main skeleton helpers
MAINH='$fn:"main"(int64 argc, ptr argv) -> int64 {'

# ============================================================ exit codes
for spec in "0 0" "1 1" "42 42" "255 255" "256 0" "257 1" "-1 255" "-256 0" "4294967338 42" "-214 42"; do
    set -- $spec
    case "$1" in
        0) w=zero ;; 1) w=one ;; 42) w=forty_two ;; 255) w=two_hundred_fifty_five ;; 256) w=two_hundred_fifty_six ;;
        257) w=two_hundred_fifty_seven ;; -1) w=m_one ;; -256) w=m_two_hundred_fifty_six ;;
        4294967338) w=four_billion_two_hundred_ninety_four_million_nine_hundred_sixty_seven_thousand_three_hundred_thirty_eight ;;
        -214) w=m_two_hundred_fourteen ;;
        *) echo "gen.sh: no name word for exit value $1" >&2; exit 1 ;;
    esac
    nm="exit_ret_$w"
    prog "$nm" <<EOF
\$fn:"main"(int64 argc, ptr argv) -> int64 {
    \$ret $1;
}
EOF
    : > "$nm.out"; echo "$2" > "$nm.rc"
done
prog exit_sys_seven <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $sys_exit(7);
    $ret 3;
}
EOF
: > exit_sys_seven.out; echo 7 > exit_sys_seven.rc
prog exit_sys_three_hundred <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $sys_exit(300);
    $ret 3;
}
EOF
: > exit_sys_three_hundred.out; echo 44 > exit_sys_three_hundred.rc
prog exit_noparams <<'EOF'
$fn:"main"() -> int64 {
    $ret 5;
}
EOF
: > exit_noparams.out; echo 5 > exit_noparams.rc

# ============================================================ hello world and writes
prog hello <<'EOF'
#@lib io
$fn:"main"(int64 argc, ptr argv) -> int64 {
    puts("Hello, world!\n");
    $ret 0;
}
EOF
want hello 0 <<'EOF'
Hello, world!
EOF
prog hello_escapes <<'EOF'
#@lib io
$fn:"main"(int64 argc, ptr argv) -> int64 {
    puts("a\tb\\c\"d\x41\x7a\0ignored\n");
    $ret 0;
}
EOF
printf 'a\tb\\c"dAz' > hello_escapes.out; echo 0 > hello_escapes.rc
prog hello_partial <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 r <- $sys_write(1, "abcdef\n", 3);
    $sys_write(1, "|\n", 2);
    $ret r;
}
EOF
printf 'abc|\n' > hello_partial.out; echo 3 > hello_partial.rc
prog hello_stderr <<'EOF'
#@lib io
$fn:"main"(int64 argc, ptr argv) -> int64 {
    eputs("to stderr\n");
    $ret 0;
}
EOF
: > hello_stderr.out; echo 0 > hello_stderr.rc; printf 'to stderr\n' > hello_stderr.err
prog hello_crlf_payload <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $sys_write(1, "x\r\ny\r\n", 6);
    $ret 0;
}
EOF
printf 'x\r\ny\r\n' > hello_crlf_payload.out; echo 0 > hello_crlf_payload.rc

# ============================================================ argv
prog args_echo <<'EOF'
#@lib io
#@lib itoa
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 i <- 1;
    put_i64(argc);
    put_nl();
    $while (i < argc) {
        puts(load_i64(argv + i * 8));
        put_nl();
        i <- i + 1;
    }
    $ret 0;
}
EOF
printf 'alpha\nbeta gamma\n\nlast\n' > args_echo.args
printf '5\nalpha\nbeta gamma\n\nlast\n' > args_echo.out; echo 0 > args_echo.rc
prog args_none <<'EOF'
#@lib itoa
$fn:"main"(int64 argc, ptr argv) -> int64 {
    put_i64(argc);
    put_nl();
    $ret argc;
}
EOF
printf '1\n' > args_none.out; echo 1 > args_none.rc
prog args_argv_zero <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: ptr p <- load_i64(argv);
    $if (load_u8(p) == 0) { $ret 1; }
    $if (load_i64(argv + 8 * argc) != 0) { $ret 2; }
    $ret 0;
}
EOF
: > args_argv_zero.out; echo 0 > args_argv_zero.rc
prog args_count_ret <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $ret argc * 10 + load_u8(load_i64(argv + 8));
}
EOF
printf '7\n' > args_count_ret.args; : > args_count_ret.out
# argc=2 -> 20 + '7'(55) = 75
echo 75 > args_count_ret.rc

# ============================================================ stdin / cat / wc
prog cat <<'EOF'
$buf[uint8:4096] iobuf;
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 n <- 0;
    $var: int64 off <- 0;
    $var: int64 w <- 0;
    $while (1) {
        n <- $sys_read(0, iobuf, 4096);
        $if (n <= 0) { $break; }
        off <- 0;
        $while (off < n) {
            w <- $sys_write(1, iobuf + off, n - off);
            $if (w <= 0) { $ret 1; }
            off <- off + w;
        }
    }
    $ret 0;
}
EOF
cp cat.vtra cat_empty.vtra; cp cat.vtra cat_binary.vtra; cp cat.vtra cat_big.vtra
printf 'hello\nworld\n' > cat.in; cp cat.in cat.out; echo 0 > cat.rc
: > cat_empty.in; : > cat_empty.out; echo 0 > cat_empty.rc
i=0; : > cat_binary.in
while [ $i -lt 256 ]; do printf "$(printf '\\%03o' $i)" >> cat_binary.in; i=$((i + 1)); done
cp cat_binary.in cat_binary.out; echo 0 > cat_binary.rc
awk 'BEGIN{ for (i = 0; i < 20000; i++) printf "line %d of the big cat input\n", i }' > cat_big.in
cp cat_big.in cat_big.out; echo 0 > cat_big.rc
prog wc_c <<'EOF'
#@lib itoa
$buf[uint8:4096] iobuf;
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 total <- 0;
    $var: int64 n <- 0;
    $while (1) {
        n <- $sys_read(0, iobuf, 4096);
        $if (n <= 0) { $break; }
        total <- total + n;
    }
    put_i64(total);
    put_nl();
    $ret 0;
}
EOF
cp wc_c.vtra wc_c_big.vtra; cp wc_c.vtra wc_c_empty.vtra
printf 'abc' > wc_c.in; printf '3\n' > wc_c.out; echo 0 > wc_c.rc
head -c 70000 cat_big.in > wc_c_big.in; printf '70000\n' > wc_c_big.out; echo 0 > wc_c_big.rc
: > wc_c_empty.in; printf '0\n' > wc_c_empty.out; echo 0 > wc_c_empty.rc
prog wc_l <<'EOF'
#@lib itoa
$buf[uint8:4096] iobuf;
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 lines <- 0;
    $var: int64 n <- 0;
    $var: int64 i <- 0;
    $while (1) {
        n <- $sys_read(0, iobuf, 4096);
        $if (n <= 0) { $break; }
        i <- 0;
        $while (i < n) {
            $if (load_u8(iobuf + i) == 10) { lines <- lines + 1; }
            i <- i + 1;
        }
    }
    put_i64(lines);
    put_nl();
    $ret 0;
}
EOF
cp cat_big.in wc_l.in; printf '20000\n' > wc_l.out; echo 0 > wc_l.rc
prog upper <<'EOF'
$buf[uint8:4096] iobuf;
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 n <- 0;
    $var: int64 i <- 0;
    $var: int64 c <- 0;
    $while (1) {
        n <- $sys_read(0, iobuf, 4096);
        $if (n <= 0) { $break; }
        i <- 0;
        $while (i < n) {
            c <- load_u8(iobuf + i);
            $if (c >= 97 && c <= 122) { store_u8(iobuf + i, c - 32); }
            i <- i + 1;
        }
        $sys_write(1, iobuf, n);
    }
    $ret 0;
}
EOF
printf 'The quick brown fox, 123 jumps {over} the lazy dog~\n' > upper.in
printf 'The quick brown fox, 123 jumps {over} the lazy dog~\n' | tr 'a-z' 'A-Z' > upper.out; echo 0 > upper.rc
prog rev_stdin <<'EOF'
#@lib rdall
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 n <- read_all();
    $var: int64 i <- 0;
    $var: int64 j <- n - 1;
    $var: int64 t <- 0;
    $while (i < j) {
        t <- load_u8(inbuf + i);
        store_u8(inbuf + i, load_u8(inbuf + j));
        store_u8(inbuf + j, t);
        i <- i + 1;
        j <- j - 1;
    }
    $sys_write(1, inbuf, n);
    $ret 0;
}
EOF
printf 'abc\n12345' > rev_stdin.in; printf '54321\ncba' > rev_stdin.out; echo 0 > rev_stdin.rc
prog rev_buf <<'EOF'
#@lib io
$buf[uint8:64] tmp;
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: ptr s <- "Vetra-0 compiler";
    $var: int64 n <- slen(s);
    $var: int64 i <- 0;
    $while (i < n) {
        store_u8(tmp + i, load_u8(s + (n - 1 - i)));
        i <- i + 1;
    }
    store_u8(tmp + n, 10);
    $sys_write(1, tmp, n + 1);
    $ret n;
}
EOF
{ printf 'Vetra-0 compiler' | rev; echo; } > rev_buf.out; echo 16 > rev_buf.rc

# ============================================================ decimal and hex printing, literals
prog dec_extremes <<'EOF'
#@lib itoa
$fn:"main"(int64 argc, ptr argv) -> int64 {
    put_i64(9223372036854775807); put_nl();
    put_i64(-9223372036854775807 - 1); put_nl();
    put_i64(0); put_nl();
    put_i64(-1); put_nl();
    put_i64(1); put_nl();
    put_i64(-10); put_nl();
    put_i64(1000000000000); put_nl();
    $ret 0;
}
EOF
want dec_extremes 0 <<'EOF'
9223372036854775807
-9223372036854775808
0
-1
1
-10
1000000000000
EOF
prog dec_literals <<'EOF'
#@lib itoa
$fn:"main"(int64 argc, ptr argv) -> int64 {
    put_i64(0xff); put_nl();
    put_i64(0b1010); put_nl();
    put_i64(1_000_000); put_nl();
    put_i64(0xFF_FF); put_nl();
    put_i64(0b1111_0000); put_nl();
    put_i64(0xFFFFFFFFFFFFFFFF); put_nl();
    put_i64(9223372036854775808); put_nl();
    put_i64(18446744073709551615); put_nl();
    put_i64(0x8000000000000000); put_nl();
    put_i64(0x7FFFFFFFFFFFFFFF); put_nl();
    put_i64(007); put_nl();
    put_i64(0); put_nl();
    put_i64(-0x10); put_nl();
    put_i64(0b0); put_nl();
    put_i64(0x0); put_nl();
    $ret 0;
}
EOF
want dec_literals 0 <<'EOF'
255
10
1000000
65535
240
-1
-9223372036854775808
-1
-9223372036854775808
9223372036854775807
7
0
-16
0
0
EOF
prog dec_powers <<'EOF'
#@lib itoa
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 v <- 1;
    $var: int64 k <- 0;
    $while (k < 19) {
        put_i64(v); put_nl();
        put_i64(0 - v); put_nl();
        v <- v * 10;
        k <- k + 1;
    }
    $ret 0;
}
EOF
awk 'BEGIN{ v = "1"; for (k = 0; k < 19; k++) { print v; print "-" v; v = v "0" } }' > dec_powers.out; echo 0 > dec_powers.rc
prog dec_pow_two <<'EOF'
#@lib itoa
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 v <- 1;
    $var: int64 k <- 0;
    $while (k < 64) {
        put_i64(v); put_nl();
        v <- v + v;
        k <- k + 1;
    }
    $ret 0;
}
EOF
uawk 'BEGIN{ v = u_from(1); for (k = 0; k < 64; k++) { print u_sdec(v); v = u_add(v, v) } }' > dec_pow_two.out; echo 0 > dec_pow_two.rc
prog hex_basic <<'EOF'
#@lib hex
$fn:"main"(int64 argc, ptr argv) -> int64 {
    put_hex(0); $sys_write(1, "\n", 1);
    put_hex(255); $sys_write(1, "\n", 1);
    put_hex(-1); $sys_write(1, "\n", 1);
    put_hex(0xDEADBEEF); $sys_write(1, "\n", 1);
    put_hex(-9223372036854775807 - 1); $sys_write(1, "\n", 1);
    put_hex(0x0123456789abcdef); $sys_write(1, "\n", 1);
    put_hex(0xCBF29CE484222325); $sys_write(1, "\n", 1);
    $ret 0;
}
EOF
want hex_basic 0 <<'EOF'
0000000000000000
00000000000000ff
ffffffffffffffff
00000000deadbeef
8000000000000000
0123456789abcdef
cbf29ce484222325
EOF
prog hex_lit_roundtrip <<'EOF'
#@lib hex
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 v <- 1;
    $var: int64 i <- 0;
    $while (i < 16) {
        put_hex(v * 0x1111 + i); $sys_write(1, "\n", 1);
        v <- v * 16 + 3;
        i <- i + 1;
    }
    $ret 0;
}
EOF
uawk 'BEGIN{ v = u_from(1); for (i = 0; i < 16; i++) { print u_add(u_mul(v, u_from(4369)), u_from(i)); v = u_add(u_mul(v, u_from(16)), u_from(3)) } }' > hex_lit_roundtrip.out; echo 0 > hex_lit_roundtrip.rc

# ============================================================ FNV-1a
fnvmain() { # fnvmain <name> <string-literal-with-quotes> <len>
    prog "$1" <<EOF
#@lib hex
#@lib fnv
\$fn:"main"(int64 argc, ptr argv) -> int64 {
    put_hex(fnv1a($2, $3));
    \$sys_write(1, "\n", 1);
    \$ret 0;
}
EOF
}
fnvmain fnv_a '"a"' 1;           printf 'af63dc4c8601ec8c\n' > fnv_a.out; echo 0 > fnv_a.rc
fnvmain fnv_foobar '"foobar"' 6; printf '85944171f73967e8\n' > fnv_foobar.out; echo 0 > fnv_foobar.rc
fnvmain fnv_empty '""' 0;        printf 'cbf29ce484222325\n' > fnv_empty.out; echo 0 > fnv_empty.rc
fnvawk() { # fnvawk <hexbytes-file-as-od>: reads bytes from stdin via od, prints fnv hex
    od -An -v -tu1 | uawk 'BEGIN{ h = "cbf29ce484222325"; P = "00000100000001b3" } { for (i = 1; i <= NF; i++) h = u_mul(u_xor(h, u_from($i)), P) } END{ print h }'
}
prog fnv_stdin <<'EOF'
#@lib hex
#@lib fnv
#@lib rdall
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 n <- read_all();
    put_hex(fnv1a(inbuf, n));
    $sys_write(1, "\n", 1);
    $ret 0;
}
EOF
awk 'BEGIN{ for (i = 0; i < 300; i++) printf "FNV line %d: the quick brown fox\n", i * 7 }' > fnv_stdin.in
fnvawk < fnv_stdin.in > fnv_stdin.out; echo 0 > fnv_stdin.rc
prog fnv_file <<'EOF'
#@lib hex
#@lib fnv
#@lib rdall
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 fd <- $sys_open(load_i64(argv + 8), 0, 0);
    $var: int64 n <- 0;
    $if (fd < 0) { $ret 2; }
    $var: int64 r <- 0;
    $while (1) {
        r <- $sys_read(fd, inbuf + n, 1048576 - n);
        $if (r <= 0) { $break; }
        n <- n + r;
    }
    $sys_close(fd);
    put_hex(fnv1a(inbuf, n));
    $sys_write(1, "\n", 1);
    $ret 0;
}
EOF
awk 'BEGIN{ for (i = 0; i < 5000; i++) printf "%c%c", (i * 37 + 11) % 256, (i * i) % 251 }' > fnv_file.dat
printf 'fnv_file.dat\n' > fnv_file.args
fnvawk < fnv_file.dat > fnv_file.out; echo 0 > fnv_file.rc
prog fnv_allbytes <<'EOF'
#@lib hex
#@lib fnv
$buf[uint8:256] tbl;
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 i <- 0;
    $while (i < 256) { store_u8(tbl + i, i); i <- i + 1; }
    put_hex(fnv1a(tbl, 256));
    $sys_write(1, "\n", 1);
    $ret 0;
}
EOF
i=0; : > /tmp/.allb.$$; while [ $i -lt 256 ]; do printf "$(printf '\\%03o' $i)" >> /tmp/.allb.$$; i=$((i+1)); done
fnvawk < /tmp/.allb.$$ > fnv_allbytes.out; rm -f /tmp/.allb.$$; echo 0 > fnv_allbytes.rc
cat > fnv_master_twenty_three.vtra <<'EOF'
$struct: Slice {
    ptr data;
    int64 len;
}

# FNV-1a 64-bit (offset basis 0xCBF29CE484222325 = -3750763034362895579 as int64)
$fn:"hash_fnv1a"(ptr buf, int64 n) -> int64 {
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
    $var: int64 h <- hash_fnv1a("a", 1);
    $if (h == -5808556873153909620) {     # 0xAF63DC4C8601EC8C as int64
        $ret 0;
    }
    $ret 1;
}
EOF
: > fnv_master_twenty_three.out; echo 0 > fnv_master_twenty_three.rc
uawk 'BEGIN{ if (u_sdec("af63dc4c8601ec8c") != "-5808556873153909620" || u_sdec("cbf29ce484222325") != "-3750763034362895579") { print "master 2.3 constants mismatch" > "/dev/stderr"; exit 1 } }' || echo "gen.sh: WARNING master 2.3 constant check failed" >&2

# ============================================================ algorithms
prog fib_rec <<'EOF'
#@lib itoa
$fn:"fib"(int64 n) -> int64 {
    $if (n < 2) { $ret n; }
    $ret fib(n - 1) + fib(n - 2);
}
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 i <- 0;
    $while (i <= 22) { put_i64(fib(i)); put_nl(); i <- i + 1; }
    $ret 0;
}
EOF
awk 'BEGIN{ a = 0; b = 1; for (i = 0; i <= 22; i++) { print a; t = a + b; a = b; b = t } }' > fib_rec.out; echo 0 > fib_rec.rc
prog fib_wrap <<'EOF'
#@lib itoa
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 a <- 0;
    $var: int64 b <- 1;
    $var: int64 t <- 0;
    $var: int64 i <- 0;
    $while (i <= 120) { put_i64(a); put_nl(); t <- a + b; a <- b; b <- t; i <- i + 1; }
    $ret 0;
}
EOF
uawk 'BEGIN{ a = u_from(0); b = u_from(1); for (i = 0; i <= 120; i++) { print u_sdec(a); t = u_add(a, b); a = b; b = t } }' > fib_wrap.out; echo 0 > fib_wrap.rc
prog factorial <<'EOF'
#@lib itoa
$fn:"fact"(int64 n) -> int64 {
    $if (n <= 1) { $ret 1; }
    $ret n * fact(n - 1);
}
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 i <- 0;
    $while (i <= 30) { put_i64(fact(i)); put_nl(); i <- i + 1; }
    $ret 0;
}
EOF
uawk 'BEGIN{ f = u_from(1); print u_sdec(f); for (i = 1; i <= 30; i++) { f = u_mul(f, u_from(i)); print u_sdec(f) } }' > factorial.out; echo 0 > factorial.rc
prog ackermann <<'EOF'
#@lib itoa
$fn:"ack"(int64 m, int64 n) -> int64 {
    $if (m == 0) { $ret n + 1; }
    $if (n == 0) { $ret ack(m - 1, 1); }
    $ret ack(m - 1, ack(m, n - 1));
}
$fn:"main"(int64 argc, ptr argv) -> int64 {
    put_i64(ack(0, 0)); put_nl();
    put_i64(ack(1, 2)); put_nl();
    put_i64(ack(2, 2)); put_nl();
    put_i64(ack(2, 3)); put_nl();
    put_i64(ack(3, 3)); put_nl();
    put_i64(ack(3, 5)); put_nl();
    $ret ack(2, 3);
}
EOF
awk 'function ack(m,n){ if(m==0) return n+1; if(n==0) return ack(m-1,1); return ack(m-1,ack(m,n-1)) } BEGIN{ print ack(0,0); print ack(1,2); print ack(2,2); print ack(2,3); print ack(3,3); print ack(3,5) }' > ackermann.out; echo 9 > ackermann.rc
prog gcd <<'EOF'
#@lib itoa
$fn:"gcd"(int64 a, int64 b) -> int64 {
    $var: int64 t <- 0;
    $while (b != 0) { t <- a % b; a <- b; b <- t; }
    $ret a;
}
$fn:"main"(int64 argc, ptr argv) -> int64 {
    put_i64(gcd(48, 18)); put_nl();
    put_i64(gcd(17, 5)); put_nl();
    put_i64(gcd(0, 7)); put_nl();
    put_i64(gcd(7, 0)); put_nl();
    put_i64(gcd(1071, 462)); put_nl();
    put_i64(gcd(1099511627776, 1048576)); put_nl();
    put_i64(gcd(832040, 514229)); put_nl();
    put_i64(gcd(123456789012, 987654321098)); put_nl();
    $ret 0;
}
EOF
awk 'function g(a,b,t){ while(b!=0){ t=a%b; a=b; b=t } return a } BEGIN{ print g(48,18); print g(17,5); print g(0,7); print g(7,0); print g(1071,462); print g(1099511627776,1048576); print g(832040,514229); print g(123456789012,987654321098) }' > gcd.out; echo 0 > gcd.rc
prog collatz <<'EOF'
#@lib itoa
$fn:"steps"(int64 n) -> int64 {
    $var: int64 c <- 0;
    $while (n != 1) {
        $if (n % 2 == 0) { n <- n // 2; } $else { n <- n * 3 + 1; }
        c <- c + 1;
    }
    $ret c;
}
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 i <- 1;
    $var: int64 best <- 0;
    $var: int64 besti <- 0;
    $var: int64 s <- 0;
    $while (i <= 10) { put_i64(steps(i)); put_nl(); i <- i + 1; }
    put_i64(steps(27)); put_nl();
    i <- 1;
    $while (i < 10000) {
        s <- steps(i);
        $if (s > best) { best <- s; besti <- i; }
        i <- i + 1;
    }
    put_i64(besti); put_nl();
    put_i64(best); put_nl();
    $ret 0;
}
EOF
awk 'function st(n,c){ c=0; while(n!=1){ if(n%2==0) n=n/2; else n=n*3+1; c++ } return c } BEGIN{ for(i=1;i<=10;i++) print st(i); print st(27); b=0; for(i=1;i<10000;i++){ s=st(i); if(s>b){b=s;bi=i} } print bi; print b }' > collatz.out; echo 0 > collatz.rc
prog sieve <<'EOF'
#@lib itoa
$buf[uint8:1048576] flags;
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 limit <- 1000000;
    $var: int64 i <- 2;
    $var: int64 j <- 0;
    $var: int64 count <- 0;
    $while (i <= limit) {
        $if (load_u8(flags + i) == 0) {
            count <- count + 1;
            $if (count <= 10) { put_i64(i); put_nl(); }
            j <- i * i;
            $while (j <= limit) { store_u8(flags + j, 1); j <- j + i; }
        }
        i <- i + 1;
    }
    put_i64(count); put_nl();
    $ret 0;
}
EOF
awk 'BEGIN{ n = 1000000; for (i = 2; i <= n; i++) c[i] = 0; k = 0; for (i = 2; i <= n; i++) if (!c[i]) { k++; if (k <= 10) print i; for (j = i * i; j <= n; j += i) c[j] = 1 } print k }' > sieve.out; echo 0 > sieve.rc
prog sieve_small <<'EOF'
#@lib itoa
$buf[uint8:128] flags;
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 i <- 2;
    $var: int64 j <- 0;
    $while (i < 100) {
        $if (load_u8(flags + i) == 0) {
            put_i64(i); $sys_write(1, " ", 1);
            j <- i + i;
            $while (j < 100) { store_u8(flags + j, 1); j <- j + i; }
        }
        i <- i + 1;
    }
    put_nl();
    $ret 0;
}
EOF
printf '2 3 5 7 11 13 17 19 23 29 31 37 41 43 47 53 59 61 67 71 73 79 83 89 97 \n' > sieve_small.out; echo 0 > sieve_small.rc
# sorting: data from the LCG x = (x*75 + 74) % 65537 (all intermediate values < 2^23, exact in awk doubles)
sortprog() { # sortprog <name> <seed> <count> <sort-body-file-marker>
    :
}
BUBBLE='    $var: int64 i <- 0;
    $var: int64 j <- 0;
    $var: int64 t <- 0;
    $while (i < n) {
        j <- 0;
        $while (j < n - 1 - i) {
            $if (load_u8(arr + j) > load_u8(arr + j + 1)) {
                t <- load_u8(arr + j);
                store_u8(arr + j, load_u8(arr + j + 1));
                store_u8(arr + j + 1, t);
            }
            j <- j + 1;
        }
        i <- i + 1;
    }'
INSERTION='    $var: int64 i <- 1;
    $var: int64 j <- 0;
    $var: int64 key <- 0;
    $while (i < n) {
        key <- load_u8(arr + i);
        j <- i - 1;
        $while (j >= 0 && load_u8(arr + j) > key) {
            store_u8(arr + j + 1, load_u8(arr + j));
            j <- j - 1;
        }
        store_u8(arr + j + 1, key);
        i <- i + 1;
    }'
mksort() { # mksort <name> <seed> <n> <body>
    prog "$1" <<EOF
#@lib itoa
\$buf[uint8:1024] arr;
\$fn:"sort"(int64 n) -> int64 {
$4
    \$ret 0;
}
\$fn:"main"(int64 argc, ptr argv) -> int64 {
    \$var: int64 n <- $3;
    \$var: int64 x <- $2;
    \$var: int64 i <- 0;
    \$while (i < n) {
        x <- (x * 75 + 74) % 65537;
        store_u8(arr + i, x % 256);
        i <- i + 1;
    }
    sort(n);
    i <- 0;
    \$while (i < n) {
        put_i64(load_u8(arr + i));
        \$if (i % 20 == 19) { put_nl(); } \$else { \$sys_write(1, " ", 1); }
        i <- i + 1;
    }
    put_nl();
    \$ret 0;
}
EOF
    awk -v s="$2" -v n="$3" 'BEGIN{ x = s; for (i = 0; i < n; i++) { x = (x * 75 + 74) % 65537; print x % 256 } }' | sort -n | awk '{ printf "%s%s", $1, (NR % 20 == 0) ? "\n" : " " } END{ print "" }' > "$1.out"
    echo 0 > "$1.rc"
}
mksort sort_bubble 1 200 "$BUBBLE"
mksort sort_insertion 77 333 "$INSERTION"
mksort sort_bubble_tiny 5 1 "$BUBBLE"
QUICK='    $var: int64 sp <- 0;
    $var: int64 lo <- 0;
    $var: int64 hi <- 0;
    $var: int64 i <- 0;
    $var: int64 j <- 0;
    $var: int64 p <- 0;
    $var: int64 t <- 0;
    store_i64(stk, 0);
    store_i64(stk + 8, n - 1);
    sp <- 2;
    $while (sp > 0) {
        sp <- sp - 2;
        lo <- load_i64(stk + sp * 8);
        hi <- load_i64(stk + sp * 8 + 8);
        $if (lo < hi) {
            p <- load_u8(arr + ((lo + hi) // 2));
            i <- lo;
            j <- hi;
            $while (i <= j) {
                $while (load_u8(arr + i) < p) { i <- i + 1; }
                $while (load_u8(arr + j) > p) { j <- j - 1; }
                $if (i <= j) {
                    t <- load_u8(arr + i);
                    store_u8(arr + i, load_u8(arr + j));
                    store_u8(arr + j, t);
                    i <- i + 1;
                    j <- j - 1;
                }
            }
            store_i64(stk + sp * 8, lo);
            store_i64(stk + sp * 8 + 8, j);
            store_i64(stk + sp * 8 + 16, i);
            store_i64(stk + sp * 8 + 24, hi);
            sp <- sp + 4;
        }
    }'
mkq() {
    prog "$1" <<EOF
#@lib itoa
\$buf[uint8:1024] arr;
\$buf[uint8:4096] stk;
\$fn:"sort"(int64 n) -> int64 {
$QUICK
    \$ret 0;
}
\$fn:"main"(int64 argc, ptr argv) -> int64 {
    \$var: int64 n <- $3;
    \$var: int64 x <- $2;
    \$var: int64 i <- 0;
    \$while (i < n) {
        x <- (x * 75 + 74) % 65537;
        store_u8(arr + i, x % 256);
        i <- i + 1;
    }
    sort(n);
    i <- 0;
    \$while (i < n) {
        put_i64(load_u8(arr + i));
        \$if (i % 20 == 19) { put_nl(); } \$else { \$sys_write(1, " ", 1); }
        i <- i + 1;
    }
    put_nl();
    \$ret 0;
}
EOF
    awk -v s="$2" -v n="$3" 'BEGIN{ x = s; for (i = 0; i < n; i++) { x = (x * 75 + 74) % 65537; print x % 256 } }' | sort -n | awk '{ printf "%s%s", $1, (NR % 20 == 0) ? "\n" : " " } END{ print "" }' > "$1.out"
    echo 0 > "$1.rc"
}
mkq sort_quick 9 400
mkq sort_quick_single 0 1
prog sort_i_sixty_four_quick_rec <<'EOF'
#@lib itoa
$buf[uint8:8192] a;
$fn:"qs"(int64 lo, int64 hi) -> int64 {
    $var: int64 i <- lo;
    $var: int64 j <- hi;
    $var: int64 p <- load_i64(a + ((lo + hi) // 2) * 8);
    $var: int64 t <- 0;
    $while (i <= j) {
        $while (load_i64(a + i * 8) < p) { i <- i + 1; }
        $while (load_i64(a + j * 8) > p) { j <- j - 1; }
        $if (i <= j) {
            t <- load_i64(a + i * 8);
            store_i64(a + i * 8, load_i64(a + j * 8));
            store_i64(a + j * 8, t);
            i <- i + 1;
            j <- j - 1;
        }
    }
    $if (lo < j) { qs(lo, j); }
    $if (i < hi) { qs(i, hi); }
    $ret 0;
}
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 n <- 500;
    $var: int64 x <- 12345;
    $var: int64 i <- 0;
    $while (i < n) {
        x <- (x * 75 + 74) % 65537;
        store_i64(a + i * 8, (x - 32768) * 1000003);
        i <- i + 1;
    }
    qs(0, n - 1);
    i <- 0;
    $while (i < n) { put_i64(load_i64(a + i * 8)); put_nl(); i <- i + 1; }
    $ret 0;
}
EOF
awk 'BEGIN{ x = 12345; for (i = 0; i < 500; i++) { x = (x * 75 + 74) % 65537; printf "%d\n", (x - 32768) * 1000003 } }' | sort -n > sort_i_sixty_four_quick_rec.out; echo 0 > sort_i_sixty_four_quick_rec.rc

# ============================================================ structs
prog struct_rw <<'EOF'
#@lib itoa
$struct: Point {
    int64 px;
    int64 py;
    int64 pz;
}
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: Point p <- $sys_mmap(4096);
    p.px <- 10;
    p.py <- -20;
    p.pz <- p.px + p.py;
    put_i64(p.px); put_nl();
    put_i64(p.py); put_nl();
    put_i64(p.pz); put_nl();
    p.px <- p.px * p.px;
    put_i64(p.px); put_nl();
    put_i64(load_i64(p)); put_nl();
    put_i64(load_i64(p + 16)); put_nl();
    $ret 0;
}
EOF
want struct_rw 0 <<'EOF'
10
-20
-10
100
100
-10
EOF
prog struct_list <<'EOF'
#@lib itoa
$struct: Node {
    int64 val;
    ptr next;
}
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: ptr arena <- $sys_mmap(65536);
    $var: int64 used <- 0;
    $var: Node head <- 0;
    $var: Node n <- 0;
    $var: Node prev <- 0;
    $var: Node cur <- 0;
    $var: Node nx <- 0;
    $var: int64 i <- 1;
    $var: int64 sum <- 0;
    $while (i <= 100) {
        n <- arena + used;
        used <- used + 16;
        n.val <- i;
        n.next <- head;
        head <- n;
        i <- i + 1;
    }
    cur <- head;
    $while (cur != 0) { sum <- sum + cur.val; cur <- cur.next; }
    put_i64(sum); put_nl();
    prev <- 0;
    cur <- head;
    $while (cur != 0) {
        nx <- cur.next;
        cur.next <- prev;
        prev <- cur;
        cur <- nx;
    }
    head <- prev;
    cur <- head;
    i <- 0;
    $while (i < 5) { put_i64(cur.val); put_nl(); cur <- cur.next; i <- i + 1; }
    $ret 0;
}
EOF
want struct_list 0 <<'EOF'
5050
1
2
3
4
5
EOF
# structs with N fields: field k <- k*k + 1, sum printed, plus the last field read through load_i64
for nf in 1 2 8 20 40; do
    case $nf in 1) nfw=one ;; 2) nfw=two ;; 8) nfw=eight ;; 20) nfw=twenty ;; 40) nfw=forty ;; *) echo "gen.sh: no name word for $nf" >&2; exit 1 ;; esac
    nm=struct_fields_$nfw
    {
        echo '#@lib itoa'
        echo '$struct: Rec {'
        k=0; while [ $k -lt $nf ]; do echo "    int64 f$k;"; k=$((k+1)); done
        echo '}'
        echo '$fn:"fill"(Rec r) -> int64 {'
        k=0; while [ $k -lt $nf ]; do echo "    r.f$k <- $k * $k + 1;"; k=$((k+1)); done
        echo '    $ret 0;'
        echo '}'
        echo '$fn:"sum"(Rec r) -> int64 {'
        echo '    $var: int64 s <- 0;'
        k=0; while [ $k -lt $nf ]; do echo "    s <- s + r.f$k;"; k=$((k+1)); done
        echo '    $ret s;'
        echo '}'
        echo '$fn:"main"(int64 argc, ptr argv) -> int64 {'
        echo '    $var: Rec r <- $sys_mmap(4096);'
        echo '    fill(r);'
        echo '    put_i64(sum(r)); put_nl();'
        echo "    put_i64(load_i64(r + 8 * $((nf - 1)))); put_nl();"
        echo "    put_i64(r.f0); put_nl();"
        echo '    $ret 0;'
        echo '}'
    } | prog "$nm"
    awk -v n=$nf 'BEGIN{ s = 0; for (k = 0; k < n; k++) s += k * k + 1; print s; print (n - 1) * (n - 1) + 1; print 1 }' > "$nm.out"
    echo 0 > "$nm.rc"
done
prog struct_args <<'EOF'
#@lib itoa
$struct: Acc {
    int64 total;
    int64 count;
}
$fn:"add"(Acc a, int64 v) -> int64 {
    a.total <- a.total + v;
    a.count <- a.count + 1;
    $ret a.count;
}
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: Acc a <- $sys_mmap(4096);
    $var: int64 i <- 1;
    $while (i <= 10) { add(a, i * i); i <- i + 1; }
    put_i64(a.total); put_nl();
    put_i64(a.count); put_nl();
    $ret 0;
}
EOF
want struct_args 0 <<'EOF'
385
10
EOF
prog struct_two_types <<'EOF'
#@lib itoa
$struct: Pair {
    int64 first;
    int64 second;
}
$struct: Triple {
    int64 ta;
    int64 tb;
    int64 tc;
}
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: Pair p <- $sys_mmap(4096);
    $var: Triple t <- $sys_mmap(4096);
    p.first <- 1; p.second <- 2;
    t.ta <- 30; t.tb <- 40; t.tc <- 50;
    put_i64(p.first + p.second + t.ta + t.tb + t.tc); put_nl();
    put_i64(p.second); put_nl();
    put_i64(t.tc); put_nl();
    $ret 0;
}
EOF
want struct_two_types 0 <<'EOF'
123
2
50
EOF

# ============================================================ strings
prog str_len <<'EOF'
#@lib io
#@lib itoa
$fn:"main"(int64 argc, ptr argv) -> int64 {
    put_i64(slen("")); put_nl();
    put_i64(slen("a")); put_nl();
    put_i64(slen("hello world")); put_nl();
    put_i64(slen("tab\there")); put_nl();
    put_i64(slen("nul\0inside")); put_nl();
    put_i64(slen("\x41\x42\x43")); put_nl();
    $ret 0;
}
EOF
want str_len 0 <<'EOF'
0
1
11
8
3
3
EOF
prog str_cmp <<'EOF'
#@lib itoa
$fn:"strcmp"(ptr a, ptr b) -> int64 {
    $var: int64 i <- 0;
    $var: int64 x <- 0;
    $var: int64 y <- 0;
    $while (1) {
        x <- load_u8(a + i);
        y <- load_u8(b + i);
        $if (x < y) { $ret -1; }
        $if (x > y) { $ret 1; }
        $if (x == 0) { $ret 0; }
        i <- i + 1;
    }
    $ret 0;
}
$fn:"main"(int64 argc, ptr argv) -> int64 {
    put_i64(strcmp("abc", "abc")); put_nl();
    put_i64(strcmp("abc", "abd")); put_nl();
    put_i64(strcmp("abd", "abc")); put_nl();
    put_i64(strcmp("ab", "abc")); put_nl();
    put_i64(strcmp("abc", "ab")); put_nl();
    put_i64(strcmp("", "")); put_nl();
    put_i64(strcmp("", "a")); put_nl();
    put_i64(strcmp("\xff", "a")); put_nl();
    $ret 0;
}
EOF
want str_cmp 0 <<'EOF'
0
-1
1
-1
1
0
-1
1
EOF
prog str_copy <<'EOF'
#@lib io
$buf[uint8:64] dst;
$fn:"copy"(ptr d, ptr s) -> int64 {
    $var: int64 i <- 0;
    $while (load_u8(s + i) != 0) { store_u8(d + i, load_u8(s + i)); i <- i + 1; }
    store_u8(d + i, 0);
    $ret i;
}
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 n <- copy(dst, "copied string");
    puts(dst); puts("\n");
    n <- n + copy(dst, "short");
    puts(dst); puts("\n");
    $ret n;
}
EOF
want str_copy 0 <<'EOF'
copied string
short
EOF
echo 18 > str_copy.rc
prog str_index <<'EOF'
#@lib io
#@lib itoa
$fn:"find"(ptr s, int64 c) -> int64 {
    $var: int64 i <- 0;
    $while (load_u8(s + i) != 0) {
        $if (load_u8(s + i) == c) { $ret i; }
        i <- i + 1;
    }
    $ret -1;
}
$fn:"main"(int64 argc, ptr argv) -> int64 {
    put_i64(find("hello world", 111)); put_nl();
    put_i64(find("hello world", 119)); put_nl();
    put_i64(find("hello world", 122)); put_nl();
    put_i64(find("", 97)); put_nl();
    $ret 0;
}
EOF
want str_index 0 <<'EOF'
4
6
-1
-1
EOF
prog str_atoi <<'EOF'
#@lib itoa
$fn:"atoi"(ptr s) -> int64 {
    $var: int64 i <- 0;
    $var: int64 neg <- 0;
    $var: int64 v <- 0;
    $if (load_u8(s) == 45) { neg <- 1; i <- 1; }
    $while (load_u8(s + i) >= 48 && load_u8(s + i) <= 57) {
        v <- v * 10 + (load_u8(s + i) - 48);
        i <- i + 1;
    }
    $if (neg == 1) { $ret 0 - v; }
    $ret v;
}
$fn:"main"(int64 argc, ptr argv) -> int64 {
    put_i64(atoi("0")); put_nl();
    put_i64(atoi("12345")); put_nl();
    put_i64(atoi("-98765")); put_nl();
    put_i64(atoi("9223372036854775807")); put_nl();
    put_i64(atoi("-9223372036854775808")); put_nl();
    put_i64(atoi("42abc")); put_nl();
    put_i64(atoi("")); put_nl();
    $ret 0;
}
EOF
want str_atoi 0 <<'EOF'
0
12345
-98765
9223372036854775807
-9223372036854775808
42
0
EOF
prog str_upper_words <<'EOF'
#@lib io
$buf[uint8:128] w;
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: ptr s <- "the quick brown fox";
    $var: int64 i <- 0;
    $var: int64 c <- 0;
    $var: int64 start <- 1;
    $while (load_u8(s + i) != 0) {
        c <- load_u8(s + i);
        $if (start == 1 && c >= 97 && c <= 122) { c <- c - 32; }
        start <- 0;
        $if (c == 32) { start <- 1; }
        store_u8(w + i, c);
        i <- i + 1;
    }
    store_u8(w + i, 10);
    $sys_write(1, w, i + 1);
    $ret 0;
}
EOF
want str_upper_words 0 <<'EOF'
The Quick Brown Fox
EOF
prog str_same_literal <<'EOF'
#@lib io
$fn:"main"(int64 argc, ptr argv) -> int64 {
    puts("dup\n");
    puts("dup\n");
    puts("dup");
    puts("\n");
    $ret 0;
}
EOF
want str_same_literal 0 <<'EOF'
dup
dup
dup
EOF

# ============================================================ precedence, mutual recursion, expression depth
prog prec_table <<'EOF'
#@lib itoa
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 one <- 1;
    $var: int64 five <- 5;
    put_i64(1 + 2 * 3); put_nl();
    put_i64((1 + 2) * 3); put_nl();
    put_i64(10 - 4 - 3); put_nl();
    put_i64(2 * 3 % 4); put_nl();
    put_i64(100 // 7 // 2); put_nl();
    put_i64(one <&s 3 + 1); put_nl();
    put_i64(five & 3 | 8); put_nl();
    put_i64(6 ^ 3 & 5); put_nl();
    put_i64(1 | 2 ^ 3); put_nl();
    put_i64(-2 * 3); put_nl();
    put_i64(~0); put_nl();
    put_i64(- -5); put_nl();
    put_i64(3 > 2 == 1); put_nl();
    put_i64(1 && 2 || 0); put_nl();
    put_i64(0 || 0 && 1); put_nl();
    put_i64(-7 // 2); put_nl();
    put_i64(2 + 3 <&s 1); put_nl();
    put_i64(five >&s 1 + 0); put_nl();
    put_i64(!0 + 1); put_nl();
    put_i64(!five); put_nl();
    put_i64(1 < 2 == 2 > 1); put_nl();
    put_i64(7 & 3 == 3); put_nl();
    put_i64(2 * (3 + 4) * 5); put_nl();
    put_i64(~five + 1); put_nl();
    put_i64(1 - -1); put_nl();
    $ret 0;
}
EOF
# hand-evaluated: 7 9 3 2 7 16 9 7 1 -6 -1 5 1 1 0 -4 10 2 2 0 1 1 70 -5 2
# note 7 & 3 == 3 : == binds tighter than &, so 7 & (3 == 3) = 7 & 1 = 1
want prec_table 0 <<'EOF'
7
9
3
2
7
16
9
7
1
-6
-1
5
1
1
0
-4
10
2
2
0
1
1
70
-5
2
EOF
prog mutual_rec <<'EOF'
#@lib itoa
$fn:"is_even"(int64 n) -> int64 {
    $if (n == 0) { $ret 1; }
    $ret is_odd(n - 1);
}
$fn:"is_odd"(int64 n) -> int64 {
    $if (n == 0) { $ret 0; }
    $ret is_even(n - 1);
}
$fn:"main"(int64 argc, ptr argv) -> int64 {
    put_i64(is_even(0)); put_nl();
    put_i64(is_even(10)); put_nl();
    put_i64(is_even(7)); put_nl();
    put_i64(is_odd(7)); put_nl();
    put_i64(is_even(1000)); put_nl();
    put_i64(is_odd(1001)); put_nl();
    $ret is_even(5);
}
EOF
want mutual_rec 0 <<'EOF'
1
1
0
1
1
1
EOF
echo 0 > mutual_rec.rc
prog forward_chain <<'EOF'
#@lib itoa
$fn:"a"(int64 x) -> int64 { $ret b(x + 1) * 2; }
$fn:"main"(int64 argc, ptr argv) -> int64 {
    put_i64(a(1)); put_nl();
    put_i64(d(5)); put_nl();
    $ret 0;
}
$fn:"b"(int64 x) -> int64 { $ret c(x + 1) + 1; }
$fn:"c"(int64 x) -> int64 { $ret x * 10; }
$fn:"d"(int64 x) -> int64 { $ret a(x) + c(x); }
EOF
# a(1)=b(2)*2 ; b(2)=c(3)+1=31 ; a(1)=62.  d(5)=a(5)+c(5)=b(6)*2+50=(c(7)+1)*2+50=71*2+50=192
want forward_chain 0 <<'EOF'
62
192
EOF
n=200
{
    echo '#@lib itoa'
    echo '$fn:"main"(int64 argc, ptr argv) -> int64 {'
    printf '    put_i64('; k=0; while [ $k -lt $n ]; do printf '('; k=$((k+1)); done; printf '1'; k=0; while [ $k -lt $n ]; do printf ' + 1)'; k=$((k+1)); done; echo '); put_nl();'
    printf '    put_i64('; k=0; while [ $k -lt $n ]; do printf '1 + ('; k=$((k+1)); done; printf '1'; k=0; while [ $k -lt $n ]; do printf ')'; k=$((k+1)); done; echo '); put_nl();'
    printf '    put_i64(1'; k=0; while [ $k -lt 1000 ]; do printf ' + %d' $k; k=$((k+1)); done; echo '); put_nl();'
    printf '    put_i64('; k=0; while [ $k -lt 60 ]; do printf '2 * ('; k=$((k+1)); done; printf '1'; k=0; while [ $k -lt 60 ]; do printf ')'; k=$((k+1)); done; echo '); put_nl();'
    echo '    $ret 0;'
    echo '}'
} | prog expr_deep
awk 'BEGIN{ print 201; print 201; s = 1; for (k = 0; k < 1000; k++) s += k; print s; print "1152921504606846976" }' > expr_deep.out; echo 0 > expr_deep.rc

# ============================================================ intrinsics
prog sys_errors <<'EOF'
#@lib itoa
$buf[uint8:16] b;
$fn:"main"(int64 argc, ptr argv) -> int64 {
    put_i64($sys_write(9, "x", 1)); put_nl();
    put_i64($sys_close(77)); put_nl();
    put_i64($sys_read(88, b, 1)); put_nl();
    put_i64($sys_open("/nonexistent-dir-vetra/file", 0, 0)); put_nl();
    put_i64($sys_open(".", 1, 0)); put_nl();
    put_i64($sys_open("", 0, 0)); put_nl();
    $ret 0;
}
EOF
want sys_errors 0 <<'EOF'
-9
-9
-9
-2
-21
-2
EOF
prog sys_file_roundtrip <<'EOF'
#@lib itoa
$buf[uint8:64] b;
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 fd <- $sys_open("t.dat", 577, 420);
    $var: int64 n <- 0;
    $if (fd < 0) { $ret 1; }
    put_i64($sys_write(fd, "hello file\n", 11)); put_nl();
    put_i64($sys_close(fd)); put_nl();
    fd <- $sys_open("t.dat", 0, 0);
    $if (fd < 0) { $ret 2; }
    n <- $sys_read(fd, b, 64);
    put_i64(n); put_nl();
    $sys_write(1, b, n);
    put_i64($sys_read(fd, b, 64)); put_nl();
    $sys_close(fd);
    $ret 0;
}
EOF
want sys_file_roundtrip 0 <<'EOF'
11
0
11
hello file
0
EOF
prog sys_mmap_rw <<'EOF'
#@lib itoa
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: ptr m <- $sys_mmap(1048576);
    $var: int64 i <- 0;
    $var: int64 s <- 0;
    $if (m < 0) { $ret 1; }
    $while (i < 1048576) { s <- s + load_u8(m + i); i <- i + 4096; }
    put_i64(s); put_nl();
    i <- 0;
    $while (i < 1048576) { store_u8(m + i, i // 4096 % 251); i <- i + 4096; }
    i <- 0;
    $while (i < 1048576) { s <- s + load_u8(m + i); i <- i + 4096; }
    put_i64(s); put_nl();
    store_i64(m + 1048568, -5);
    put_i64(load_i64(m + 1048568)); put_nl();
    $ret 0;
}
EOF
awk 'BEGIN{ s = 0; for (i = 0; i < 256; i++) s += i % 251; print 0; print s; print -5 }' > sys_mmap_rw.out; echo 0 > sys_mmap_rw.rc
prog sys_mmap_two <<'EOF'
#@lib itoa
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: ptr a <- $sys_mmap(8192);
    $var: ptr b <- $sys_mmap(8192);
    store_i64(a, 111);
    store_i64(b, 222);
    put_i64(load_i64(a)); put_nl();
    put_i64(load_i64(b)); put_nl();
    put_i64(a != b); put_nl();
    put_i64(a % 4096); put_nl();
    $ret 0;
}
EOF
want sys_mmap_two 0 <<'EOF'
111
222
1
0
EOF
prog sys_exit_midway <<'EOF'
$fn:"stop"(int64 c) -> int64 {
    $sys_exit(c);
    $ret 0;
}
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $sys_write(1, "a", 1);
    stop(3);
    $sys_write(1, "b", 1);
    $ret 9;
}
EOF
printf 'a' > sys_exit_midway.out; echo 3 > sys_exit_midway.rc
prog sys_read_short <<'EOF'
#@lib itoa
$buf[uint8:16] b;
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 n <- $sys_read(0, b, 2);
    put_i64(n); put_nl();
    $sys_write(1, b, n); put_nl();
    n <- $sys_read(0, b, 16);
    put_i64(n); put_nl();
    $sys_write(1, b, n);
    put_i64($sys_read(0, b, 16)); put_nl();
    $ret 0;
}
EOF
printf 'abcdef\n' > sys_read_short.in
printf '2\nab\n5\ncdef\n0\n' > sys_read_short.out; echo 0 > sys_read_short.rc
prog sys_read_eof <<'EOF'
#@lib itoa
$buf[uint8:16] b;
$fn:"main"(int64 argc, ptr argv) -> int64 {
    put_i64($sys_read(0, b, 16)); put_nl();
    $ret 0;
}
EOF
: > sys_read_eof.in; printf '0\n' > sys_read_eof.out; echo 0 > sys_read_eof.rc
prog sys_write_zero <<'EOF'
#@lib itoa
$fn:"main"(int64 argc, ptr argv) -> int64 {
    put_i64($sys_write(1, "zzz", 0)); put_nl();
    $ret 0;
}
EOF
printf '0\n' > sys_write_zero.out; echo 0 > sys_write_zero.rc
prog sys_close_twice <<'EOF'
#@lib itoa
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 fd <- $sys_open("c.dat", 577, 420);
    put_i64($sys_close(fd)); put_nl();
    put_i64($sys_close(fd)); put_nl();
    $ret 0;
}
EOF
printf '0\n-9\n' > sys_close_twice.out; echo 0 > sys_close_twice.rc

# ============================================================ memory intrinsics
prog mem_u_eight <<'EOF'
#@lib itoa
$buf[uint8:16] m;
$fn:"main"(int64 argc, ptr argv) -> int64 {
    store_u8(m, 511);
    put_i64(load_u8(m)); put_nl();
    store_u8(m + 1, -1);
    put_i64(load_u8(m + 1)); put_nl();
    store_u8(m + 2, 65);
    put_i64(load_u8(m + 2)); put_nl();
    store_u8(m + 3, 256);
    put_i64(load_u8(m + 3)); put_nl();
    put_i64(load_u8(m + 4)); put_nl();
    $ret 0;
}
EOF
want mem_u_eight 0 <<'EOF'
255
255
65
0
0
EOF
prog mem_i_sixty_four <<'EOF'
#@lib itoa
$buf[uint8:64] m;
$fn:"main"(int64 argc, ptr argv) -> int64 {
    store_i64(m, -1);
    put_i64(load_i64(m)); put_nl();
    store_i64(m + 8, 9223372036854775807);
    put_i64(load_i64(m + 8)); put_nl();
    store_i64(m + 16, 0x8000000000000000);
    put_i64(load_i64(m + 16)); put_nl();
    store_i64(m + 25, 1234567890123);
    put_i64(load_i64(m + 25)); put_nl();
    put_i64(load_i64(m + 8) + load_i64(m)); put_nl();
    $ret 0;
}
EOF
want mem_i_sixty_four 0 <<'EOF'
-1
9223372036854775807
-9223372036854775808
1234567890123
9223372036854775806
EOF
prog mem_endian <<'EOF'
#@lib itoa
$buf[uint8:16] m;
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 i <- 0;
    store_i64(m, 0x0102030405060708);
    $while (i < 8) { put_i64(load_u8(m + i)); $sys_write(1, " ", 1); i <- i + 1; }
    put_nl();
    store_u8(m, 0xAA);
    store_u8(m + 7, 0x11);
    put_i64(load_i64(m) >&s 56); put_nl();
    put_i64(load_i64(m) & 255); put_nl();
    $ret 0;
}
EOF
want mem_endian 0 <<'EOF'
8 7 6 5 4 3 2 1 
17
170
EOF
prog mem_addr_of <<'EOF'
#@lib itoa
$fn:"poke"(ptr p, int64 v) -> int64 {
    store_i64(p, v);
    $ret 0;
}
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 x <- 5;
    $var: int64 y <- 6;
    poke(addr_of(x), 100);
    store_i64(addr_of(y), load_i64(addr_of(x)) + 1);
    put_i64(x); put_nl();
    put_i64(y); put_nl();
    put_i64(addr_of(x) != addr_of(y)); put_nl();
    $ret 0;
}
EOF
want mem_addr_of 0 <<'EOF'
100
101
1
EOF
prog mem_ptr_arith <<'EOF'
#@lib itoa
$buf[uint8:64] m;
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: ptr p <- m;
    $var: ptr q <- m + 40;
    put_i64(q - p); put_nl();
    put_i64(p - q); put_nl();
    put_i64((p + 8) - p); put_nl();
    store_u8(p + 3, 77);
    put_i64(load_u8(m + 3)); put_nl();
    put_i64(p == m); put_nl();
    $ret 0;
}
EOF
want mem_ptr_arith 0 <<'EOF'
40
-40
8
77
1
EOF
prog mem_bufs_distinct <<'EOF'
#@lib itoa
$buf[uint8:100] ba;
$buf[uint8:100] bb;
$buf[uint8:1] bc;
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 i <- 0;
    $var: int64 s <- 0;
    $while (i < 100) { store_u8(ba + i, 1); store_u8(bb + i, 2); i <- i + 1; }
    store_u8(bc, 9);
    i <- 0;
    $while (i < 100) { s <- s + load_u8(ba + i) * 1000 + load_u8(bb + i); i <- i + 1; }
    put_i64(s); put_nl();
    put_i64(load_u8(bc)); put_nl();
    $ret 0;
}
EOF
want mem_bufs_distinct 0 <<'EOF'
100200
9
EOF
prog mem_bss_zero <<'EOF'
#@lib itoa
$buf[uint8:65536] z;
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 i <- 0;
    $var: int64 s <- 0;
    $while (i < 65536) { s <- s + load_u8(z + i); i <- i + 1; }
    put_i64(s); put_nl();
    $ret 0;
}
EOF
printf '0\n' > mem_bss_zero.out; echo 0 > mem_bss_zero.rc

# ============================================================ shifts
prog shift_arith <<'EOF'
#@lib itoa
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 a <- -16;
    $var: int64 m1 <- -1;
    $var: int64 mn <- -9223372036854775807 - 1;
    $var: int64 p <- 1000;
    put_i64(a >&s 2); put_nl();
    put_i64(m1 >&s 63); put_nl();
    put_i64(m1 >&s 1); put_nl();
    put_i64(mn >&s 63); put_nl();
    put_i64(mn >&s 62); put_nl();
    put_i64(p >&s 3); put_nl();
    put_i64(p >&s 0); put_nl();
    put_i64(a >&s 70); put_nl();
    put_i64(-7 >&s 1); put_nl();
    $ret 0;
}
EOF
# -16>>2=-4; -1>>63=-1; -1>>1=-1; MIN>>63=-1; MIN>>62=-2; 1000>>3=125; 1000>>0=1000; -16>>(70&63=6) = -1; -7>>1=-4
want shift_arith 0 <<'EOF'
-4
-1
-1
-1
-2
125
1000
-1
-4
EOF
prog shift_logical <<'EOF'
#@lib itoa
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: uint64 x <- 0x8000000000000000;
    $var: uint64 y <- 0xFFFFFFFFFFFFFFFF;
    $var: uint8 b <- 200;
    $var: uint8 c <- 240;
    put_i64(x >&s 63); put_nl();
    put_i64(x >&s 1); put_nl();
    put_i64(y >&s 1); put_nl();
    put_i64(y >&s 60); put_nl();
    put_i64(y >&s 64); put_nl();
    put_i64(b >&s 1); put_nl();
    put_i64(b >&s 7); put_nl();
    put_i64(c >&s 4); put_nl();
    $ret 0;
}
EOF
want shift_logical 0 <<'EOF'
1
4611686018427387904
9223372036854775807
15
-1
100
1
15
EOF
prog shift_left_mask <<'EOF'
#@lib itoa
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 one <- 1;
    $var: int64 k <- 0;
    $var: int64 neg <- -1;
    put_i64(one <&s 0); put_nl();
    put_i64(one <&s 3); put_nl();
    put_i64(one <&s 62); put_nl();
    put_i64(one <&s 63); put_nl();
    put_i64(one <&s 64); put_nl();
    put_i64(one <&s 65); put_nl();
    put_i64(one <&s 127); put_nl();
    put_i64(one <&s 128); put_nl();
    k <- 200;
    put_i64(one <&s k); put_nl();
    put_i64(one <&s neg); put_nl();
    put_i64(neg <&s 63); put_nl();
    put_i64(neg <&s 1); put_nl();
    $ret 0;
}
EOF
# 1 -> 8 -> 2^62 -> MIN -> (64&63=0) 1 -> 2 -> (127&63=63) MIN -> 1 -> 200&63=8 -> 256 -> -1&63=63 MIN -> -1<<63 = MIN -> -2
want shift_left_mask 0 <<'EOF'
1
8
4611686018427387904
-9223372036854775808
1
2
-9223372036854775808
1
256
-9223372036854775808
-9223372036854775808
-2
EOF
prog shift_var_count <<'EOF'
#@lib hex
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 v <- 0x123456789ABCDEF0;
    $var: int64 k <- 0;
    $while (k < 64) {
        put_hex(v <&s k); $sys_write(1, " ", 1);
        put_hex(v >&s k); $sys_write(1, "\n", 1);
        k <- k + 7;
    }
    $ret 0;
}
EOF
uawk 'BEGIN{ v = "123456789abcdef0"; for (k = 0; k < 64; k += 7) print u_shl(v, k) " " u_sar(v, k) }' > shift_var_count.out; echo 0 > shift_var_count.rc

# ============================================================ comparisons
prog cmp_signed <<'EOF'
#@lib itoa
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 m1 <- -1;
    $var: int64 z <- 0;
    $var: int64 mn <- -9223372036854775807 - 1;
    $var: int64 mx <- 9223372036854775807;
    put_i64(m1 < z); put_i64(m1 > z); put_i64(mn < mx); put_i64(mn > mx);
    put_i64(mn <= mn); put_i64(mx >= mx); put_i64(mn < m1); put_i64(mx > m1);
    put_i64(m1 == m1); put_i64(m1 != z); put_i64(mn != mx); put_i64(mn == mx);
    put_nl();
    $ret 0;
}
EOF
want cmp_signed 0 <<'EOF'
101011111010
EOF
# m1<z=1 m1>z=0 mn<mx=1 mn>mx=0 mn<=mn=1 mx>=mx=1 mn<m1=1 mx>m1=1 m1==m1=1 m1!=z=1 mn!=mx=1 mn==mx=0  -> 1 0 1 0 1 1 1 1 1 1 1 0
printf '101011111110\n' > cmp_signed.out; echo 0 > cmp_signed.rc
prog cmp_unsigned <<'EOF'
#@lib itoa
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: uint64 big <- 0xFFFFFFFFFFFFFFFF;
    $var: uint64 one <- 1;
    $var: uint64 hi <- 0x8000000000000000;
    $var: uint64 lo <- 0x7FFFFFFFFFFFFFFF;
    $var: uint8 b1 <- 250;
    $var: uint8 b2 <- 5;
    put_i64(big > one); put_i64(big < one); put_i64(hi > lo); put_i64(hi < lo);
    put_i64(big >= big); put_i64(one <= big); put_i64(b1 > b2); put_i64(b1 < b2);
    put_i64(hi >= one); put_i64(lo < hi);
    put_nl();
    $ret 0;
}
EOF
# 1 0 1 0 1 1 1 0 1 1
printf '1010111011\n' > cmp_unsigned.out; echo 0 > cmp_unsigned.rc
prog cmp_signed_vs_unsigned <<'EOF'
#@lib itoa
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 sa <- -1;
    $var: int64 sb <- 1;
    $var: uint64 ua <- 0xFFFFFFFFFFFFFFFF;
    $var: uint64 ub <- 1;
    put_i64(sa > sb); put_i64(ua > ub); put_nl();
    put_i64(sa < sb); put_i64(ua < ub); put_nl();
    $ret 0;
}
EOF
printf '01\n10\n' > cmp_signed_vs_unsigned.out; echo 0 > cmp_signed_vs_unsigned.rc
prog cmp_all_ops <<'EOF'
#@lib itoa
$fn:"row"(int64 a, int64 b) -> int64 {
    put_i64(a < b); put_i64(a <= b); put_i64(a > b); put_i64(a >= b); put_i64(a == b); put_i64(a != b);
    put_nl();
    $ret 0;
}
$fn:"main"(int64 argc, ptr argv) -> int64 {
    row(3, 5);
    row(5, 5);
    row(5, 3);
    row(-1, 1);
    row(1, -1);
    row(0, 0);
    $ret 0;
}
EOF
want cmp_all_ops 0 <<'EOF'
110001
010110
001101
110001
001101
010110
EOF

# ============================================================ short circuit and booleans
prog sc_and_or <<'EOF'
#@lib itoa
$buf[uint8:16] cnt;
$fn:"hit"(int64 id, int64 v) -> int64 {
    store_i64(cnt, load_i64(cnt) + 1);
    $sys_write(1, "h", 1);
    put_i64(id);
    $ret v;
}
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 r <- 0;
    r <- hit(1, 0) && hit(2, 1);
    put_i64(r); put_nl();
    r <- hit(3, 1) && hit(4, 1);
    put_i64(r); put_nl();
    r <- hit(5, 1) || hit(6, 1);
    put_i64(r); put_nl();
    r <- hit(7, 0) || hit(8, 5);
    put_i64(r); put_nl();
    r <- hit(9, 0) || hit(10, 0);
    put_i64(r); put_nl();
    r <- 0 && hit(11, 1) || hit(12, 7);
    put_i64(r); put_nl();
    r <- hit(13, 0) && hit(14, 1) && hit(15, 1);
    put_i64(r); put_nl();
    put_i64(load_i64(cnt)); put_nl();
    $ret 0;
}
EOF
want sc_and_or 0 <<'EOF'
h10
h3h41
h51
h7h81
h9h100
h121
h130
10
EOF
prog sc_values <<'EOF'
#@lib itoa
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 a <- 5;
    $var: int64 z <- 0;
    put_i64(a && 7); put_nl();
    put_i64(z || 9); put_nl();
    put_i64(z && 9); put_nl();
    put_i64(a || z); put_nl();
    put_i64(!a); put_nl();
    put_i64(!z); put_nl();
    put_i64(!!a); put_nl();
    put_i64((a > 3) && (a < 10)); put_nl();
    put_i64(-5 && 1); put_nl();
    $ret 0;
}
EOF
want sc_values 0 <<'EOF'
1
1
0
1
0
1
1
1
1
EOF
prog sc_guard_div <<'EOF'
#@lib itoa
$fn:"safe"(int64 a, int64 b) -> int64 {
    $if (b != 0 && a // b > 2) { $ret 1; }
    $ret 0;
}
$fn:"safe2"(int64 a, int64 b) -> int64 {
    $if (b == 0 || a // b > 2) { $ret 1; }
    $ret 0;
}
$fn:"main"(int64 argc, ptr argv) -> int64 {
    put_i64(safe(10, 2)); put_i64(safe(10, 0)); put_i64(safe(1, 2)); put_i64(safe2(10, 0)); put_i64(safe2(10, 2)); put_i64(safe2(1, 2));
    put_nl();
    $ret 0;
}
EOF
printf '100110\n' > sc_guard_div.out; echo 0 > sc_guard_div.rc
prog types_bool <<'EOF'
#@lib itoa
$fn:"is_pos"(int64 v) -> bool { $ret v > 0; }
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: bool t <- true;
    $var: bool f <- false;
    $var: bool c <- 3 > 2;
    put_i64(t); put_i64(f); put_i64(c); put_i64(is_pos(5)); put_i64(is_pos(-5));
    put_nl();
    $if (t) { put_i64(11); put_nl(); }
    $if (f) { put_i64(22); put_nl(); } $else { put_i64(33); put_nl(); }
    $ret 0;
}
EOF
want types_bool 0 <<'EOF'
10110
11
33
EOF
prog types_void_fn <<'EOF'
#@lib io
$fn:"say"(ptr s) -> void {
    puts(s);
    $ret;
}
$fn:"nothing"() -> void {
    $ret;
}
$fn:"main"(int64 argc, ptr argv) -> int64 {
    say("void ok\n");
    nothing();
    $ret 0;
}
EOF
want types_void_fn 0 <<'EOF'
void ok
EOF

# ============================================================ control flow
prog ctl_nested_break_continue <<'EOF'
#@lib itoa
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 i <- 0;
    $var: int64 j <- 0;
    $var: int64 s <- 0;
    $while (i < 10) {
        j <- 0;
        $while (j < 10) {
            j <- j + 1;
            $if (j % 2 == 0) { $continue; }
            $if (j > 7) { $break; }
            s <- s + i * j;
        }
        i <- i + 1;
        $if (i == 8) { $break; }
    }
    put_i64(s); put_nl();
    put_i64(i); put_nl();
    put_i64(j); put_nl();
    $ret 0;
}
EOF
awk 'BEGIN{ i = 0; s = 0; while (i < 10) { j = 0; while (j < 10) { j++; if (j % 2 == 0) continue; if (j > 7) break; s += i * j } i++; if (i == 8) break } print s; print i; print j }' > ctl_nested_break_continue.out; echo 0 > ctl_nested_break_continue.rc
prog ctl_else_if <<'EOF'
#@lib io
#@lib itoa
$fn:"classify"(int64 n) -> int64 {
    $if (n < 0) { puts("neg"); }
    $else $if (n == 0) { puts("zero"); }
    $else $if (n < 10) { puts("small"); }
    $else $if (n < 100) { puts("medium"); }
    $else { puts("large"); }
    puts("\n");
    $ret 0;
}
$fn:"main"(int64 argc, ptr argv) -> int64 {
    classify(-5); classify(0); classify(7); classify(10); classify(99); classify(100); classify(12345);
    $ret 0;
}
EOF
want ctl_else_if 0 <<'EOF'
neg
zero
small
medium
medium
large
large
EOF
prog ctl_else_nested <<'EOF'
#@lib itoa
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 a <- 3;
    $var: int64 b <- 4;
    $if (a > b) {
        put_i64(1);
    } $else {
        $if (a == 3) {
            $if (b == 5) { put_i64(2); } $else { put_i64(3); }
        } $else {
            put_i64(4);
        }
    }
    $if (a < b) { $if (a < 0) { put_i64(5); } }
    $else { put_i64(6); }
    put_nl();
    $ret 0;
}
EOF
printf '3\n' > ctl_else_nested.out; echo 0 > ctl_else_nested.rc
prog ctl_early_ret <<'EOF'
#@lib itoa
$fn:"find"(int64 lo) -> int64 {
    $var: int64 i <- lo;
    $var: int64 j <- 0;
    $while (i < 1000) {
        j <- 0;
        $while (j < 3) {
            $if (i % 7 == 0 && i % 11 == 0) { $ret i; }
            j <- j + 1;
        }
        i <- i + 1;
    }
    $ret -1;
}
$fn:"main"(int64 argc, ptr argv) -> int64 {
    put_i64(find(100)); put_nl();
    put_i64(find(900)); put_nl();
    put_i64(find(1)); put_nl();
    $ret 0;
}
EOF
printf '154\n924\n77\n' > ctl_early_ret.out; echo 0 > ctl_early_ret.rc
prog ctl_while_zero <<'EOF'
#@lib io
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $while (0) { puts("never\n"); }
    $while (1 == 2) { puts("never\n"); }
    $if (0) { puts("never\n"); }
    puts("ok\n");
    $ret 0;
}
EOF
want ctl_while_zero 0 <<'EOF'
ok
EOF
prog ctl_triangle <<'EOF'
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 i <- 1;
    $var: int64 j <- 0;
    $while (i <= 6) {
        j <- 0;
        $while (j < i) { $sys_write(1, "*", 1); j <- j + 1; }
        $sys_write(1, "\n", 1);
        i <- i + 1;
    }
    $ret 0;
}
EOF
awk 'BEGIN{ for (i = 1; i <= 6; i++) { s = ""; for (j = 0; j < i; j++) s = s "*"; print s } }' > ctl_triangle.out; echo 0 > ctl_triangle.rc
prog ctl_sums <<'EOF'
#@lib itoa
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 i <- 1;
    $var: int64 s <- 0;
    $var: int64 sq <- 0;
    $var: int64 nd <- 0;
    $while (i <= 100000) { s <- s + i; i <- i + 1; }
    i <- 1;
    $while (i <= 1000) { sq <- sq + i * i; i <- i + 1; }
    i <- 1;
    $while (i <= 100) {
        $if (i % 3 == 0) { i <- i + 1; $continue; }
        nd <- nd + i;
        i <- i + 1;
    }
    put_i64(s); put_nl();
    put_i64(sq); put_nl();
    put_i64(nd); put_nl();
    $ret 0;
}
EOF
awk 'BEGIN{ for (i = 1; i <= 100000; i++) s += i; for (i = 1; i <= 1000; i++) q += i * i; for (i = 1; i <= 100; i++) if (i % 3) n += i; printf "%d\n%d\n%d\n", s, q, n }' > ctl_sums.out; echo 0 > ctl_sums.rc
prog ctl_break_inner_only <<'EOF'
#@lib itoa
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 outer <- 0;
    $var: int64 inner <- 0;
    $var: int64 total <- 0;
    $while (outer < 5) {
        inner <- 0;
        $while (1) {
            inner <- inner + 1;
            total <- total + 1;
            $if (inner == 3) { $break; }
        }
        outer <- outer + 1;
    }
    put_i64(outer); put_nl();
    put_i64(total); put_nl();
    $ret 0;
}
EOF
printf '5\n15\n' > ctl_break_inner_only.out; echo 0 > ctl_break_inner_only.rc
# generated: 30 nested ifs and 20 nested loops
{
    echo '#@lib itoa'
    echo '$fn:"main"(int64 argc, ptr argv) -> int64 {'
    echo '    $var: int64 x <- 0;'
    k=0; while [ $k -lt 30 ]; do echo '    $if (1) {'; k=$((k+1)); done
    echo '    x <- x + 1;'
    k=0; while [ $k -lt 30 ]; do echo '    }'; k=$((k+1)); done
    echo '    $var: int64 d <- 0;'
    k=0; while [ $k -lt 20 ]; do echo "    \$var: int64 c$k <- 0;"; echo "    \$while (c$k < 1) {"; echo "        c$k <- c$k + 1;"; k=$((k+1)); done
    echo '    d <- d + 1;'
    k=0; while [ $k -lt 20 ]; do echo '    }'; k=$((k+1)); done
    echo '    put_i64(x); put_nl();'
    echo '    put_i64(d); put_nl();'
    echo '    $ret 0;'
    echo '}'
} | prog ctl_deep_nesting
printf '1\n1\n' > ctl_deep_nesting.out; echo 0 > ctl_deep_nesting.rc
prog ctl_loop_in_loop_counts <<'EOF'
#@lib itoa
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 a <- 0;
    $var: int64 b <- 0;
    $var: int64 c <- 0;
    $var: int64 n <- 0;
    $while (a < 7) {
        b <- 0;
        $while (b < 5) {
            c <- 0;
            $while (c < 3) {
                $if ((a + b + c) % 4 == 0) { n <- n + 1; }
                c <- c + 1;
            }
            b <- b + 1;
        }
        a <- a + 1;
    }
    put_i64(n); put_nl();
    $ret 0;
}
EOF
awk 'BEGIN{ for (a = 0; a < 7; a++) for (b = 0; b < 5; b++) for (c = 0; c < 3; c++) if ((a + b + c) % 4 == 0) n++; print n }' > ctl_loop_in_loop_counts.out; echo 0 > ctl_loop_in_loop_counts.rc

# ============================================================ calls
prog call_six_args <<'EOF'
#@lib itoa
$fn:"f"(int64 a, int64 b, int64 c, int64 d, int64 e, int64 g) -> int64 {
    $ret a + 10 * b + 100 * c + 1000 * d + 10000 * e + 100000 * g;
}
$fn:"h"(int64 x) -> int64 { $ret x * 2; }
$fn:"keep"(int64 a, int64 b, int64 c, int64 d, int64 e, int64 g) -> int64 {
    h(a); h(b); h(c); h(d); h(e); h(g);
    $ret a - b + c - d + e - g;
}
$fn:"main"(int64 argc, ptr argv) -> int64 {
    put_i64(f(1, 2, 3, 4, 5, 6)); put_nl();
    put_i64(f(6, 5, 4, 3, 2, 1)); put_nl();
    put_i64(f(1 + 1, 2 * 2, h(3), h(h(2)), 10 - 5, f(0, 0, 0, 0, 0, 1))); put_nl();
    put_i64(f(f(1, 1, 1, 1, 1, 1), 0, 0, 0, 0, 0)); put_nl();
    put_i64(keep(1, 2, 3, 4, 5, 6)); put_nl();
    put_i64(keep(100, 20, 3, 4, 50, 6)); put_nl();
    $ret 0;
}
EOF
# f(2,4,6,8,5,100000) = 2+40+600+8000+50000+10^10 = 10000058642 ; f(111111,0..)=111111
want call_six_args 0 <<'EOF'
654321
123456
10000058642
111111
-3
123
EOF
prog call_param_copy <<'EOF'
#@lib itoa
$fn:"clobber"(int64 a, int64 b) -> int64 {
    a <- a + 1000;
    b <- b * 2;
    $ret a + b;
}
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 x <- 5;
    $var: int64 y <- 7;
    put_i64(clobber(x, y)); put_nl();
    put_i64(x); put_nl();
    put_i64(y); put_nl();
    $ret 0;
}
EOF
printf '1019\n5\n7\n' > call_param_copy.out; echo 0 > call_param_copy.rc
prog call_depth_ten_thousand <<'EOF'
#@lib itoa
$fn:"sum"(int64 n) -> int64 {
    $if (n == 0) { $ret 0; }
    $ret n + sum(n - 1);
}
$fn:"main"(int64 argc, ptr argv) -> int64 {
    put_i64(sum(10000)); put_nl();
    put_i64(sum(50000)); put_nl();
    $ret 0;
}
EOF
printf '50005000\n1250025000\n' > call_depth_ten_thousand.out; echo 0 > call_depth_ten_thousand.rc
prog call_result_discard <<'EOF'
#@lib itoa
$buf[uint8:8] ctr;
$fn:"bump"() -> int64 {
    store_i64(ctr, load_i64(ctr) + 1);
    $ret load_i64(ctr);
}
$fn:"main"(int64 argc, ptr argv) -> int64 {
    bump(); bump(); bump();
    1 + 2;
    put_i64(bump()); put_nl();
    $ret 0;
}
EOF
printf '4\n' > call_result_discard.out; echo 0 > call_result_discard.rc
{
    echo '#@lib itoa'
    k=0; while [ $k -lt 300 ]; do echo "\$fn:\"fn_$k\"(int64 x) -> int64 { \$ret x + $k; }"; k=$((k+1)); done
    echo '$fn:"main"(int64 argc, ptr argv) -> int64 {'
    echo '    $var: int64 v <- 0;'
    k=0; while [ $k -lt 300 ]; do echo "    v <- fn_$k(v);"; k=$((k+1)); done
    echo '    put_i64(v); put_nl();'
    echo '    $ret 0;'
    echo '}'
} | prog call_many_functions
awk 'BEGIN{ for (k = 0; k < 300; k++) v += k; print v }' > call_many_functions.out; echo 0 > call_many_functions.rc
{
    echo '#@lib itoa'
    echo '$fn:"main"(int64 argc, ptr argv) -> int64 {'
    echo '    $var: int64 v <- 0;'
    k=0; while [ $k -lt 300 ]; do echo "    v <- fn_$k(v);"; k=$((k+1)); done
    echo '    put_i64(v); put_nl();'
    echo '    $ret 0;'
    echo '}'
    k=0; while [ $k -lt 300 ]; do echo "\$fn:\"fn_$k\"(int64 x) -> int64 { \$ret x + $k; }"; k=$((k+1)); done
} | prog call_many_forward
cp call_many_functions.out call_many_forward.out; echo 0 > call_many_forward.rc
prog call_recursive_expr <<'EOF'
#@lib itoa
$fn:"pw"(int64 b, int64 e) -> int64 {
    $if (e == 0) { $ret 1; }
    $var: int64 h <- pw(b, e // 2);
    $if (e % 2 == 0) { $ret h * h; }
    $ret h * h * b;
}
$fn:"main"(int64 argc, ptr argv) -> int64 {
    put_i64(pw(2, 10)); put_nl();
    put_i64(pw(3, 20)); put_nl();
    put_i64(pw(2, 62)); put_nl();
    put_i64(pw(2, 64)); put_nl();
    put_i64(pw(-2, 63)); put_nl();
    put_i64(pw(7, 0)); put_nl();
    $ret 0;
}
EOF
uawk 'BEGIN{ print 1024; print 3486784401; print "4611686018427387904"; print 0; print u_sdec(u_shl(u_from(1), 63)); print 1 }' > call_recursive_expr.out; echo 0 > call_recursive_expr.rc
prog types_noret <<'EOF'
#@lib io
$fn:"say"(ptr s) {
    puts(s);
}
$fn:"main"(int64 argc, ptr argv) -> int64 {
    say("no ret type\n");
    $ret 0;
}
EOF
printf 'no ret type\n' > types_noret.out; echo 0 > types_noret.rc

# ============================================================ runtime traps (division)
trapprog() { # trapprog <name> <printed-before> <stmt>
    prog "$1" <<EOF
#@lib io
\$fn:"dv"(int64 a, int64 b) -> int64 { \$ret a // b; }
\$fn:"md"(int64 a, int64 b) -> int64 { \$ret a % b; }
\$fn:"main"(int64 argc, ptr argv) -> int64 {
    \$var: int64 zero <- 0;
    \$var: int64 mn <- -9223372036854775807 - 1;
    \$var: int64 m1 <- -1;
    puts("before\n");
    $3
    puts("after\n");
    \$ret 0;
}
EOF
    printf 'before\n' > "$1.out"; echo 1 > "$1.rc"
    printf 'vetra: runtime trap (arithmetic)\n' > "$1.err"
}
trapprog trap_div_zero x 'dv(5, zero);'
trapprog trap_mod_zero x 'md(5, zero);'
trapprog trap_min_div_m_one x 'dv(mn, m1);'
trapprog trap_min_mod_m_one x 'md(mn, m1);'
trapprog trap_div_zero_neg x 'dv(-5, zero);'
trapprog trap_zero_div_zero x 'dv(zero, zero);'
trapprog trap_inline x '1 + (7 // (zero * 3));'
prog trap_no_false_positive <<'EOF'
#@lib itoa
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 mn <- -9223372036854775807 - 1;
    $var: int64 m1 <- -1;
    $var: int64 one <- 1;
    $var: int64 two <- 2;
    put_i64(mn // one); put_nl();
    put_i64(mn % one); put_nl();
    put_i64(5 // m1); put_nl();
    put_i64(5 % m1); put_nl();
    put_i64((mn + 1) // m1); put_nl();
    put_i64(mn // two); put_nl();
    put_i64(mn % two); put_nl();
    put_i64(mn // 3); put_nl();
    put_i64(mn % 3); put_nl();
    put_i64(mn // -3); put_nl();
    put_i64(mn % -3); put_nl();
    put_i64(0 // m1); put_nl();
    put_i64(m1 // m1); put_nl();
    put_i64(m1 % m1); put_nl();
    $ret 0;
}
EOF
uawk 'function show(a, b) { u_sfloor(a, b); print u_sdec(U_Q); } function shr(a, b) { u_sfloor(a, b); print u_sdec(U_R) }
BEGIN{ mn = "8000000000000000"; m1 = "ffffffffffffffff"; one = u_from(1); two = u_from(2)
 show(mn, one); shr(mn, one); show(u_from(5), m1); shr(u_from(5), m1); show(u_add(mn, one), m1); show(mn, two); shr(mn, two)
 show(mn, u_from(3)); shr(mn, u_from(3)); m3 = u_neg(u_from(3)); show(mn, m3); shr(mn, m3); show(u_from(0), m1); show(m1, m1); shr(m1, m1) }' > trap_no_false_positive.out; echo 0 > trap_no_false_positive.rc

# ============================================================ arithmetic semantics spot checks (exact values from u_sixty_four.awk)
prog ops_wrap <<'EOF'
#@lib itoa
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 mx <- 9223372036854775807;
    $var: int64 mn <- -9223372036854775807 - 1;
    $var: int64 two <- 2;
    $var: int64 m1 <- -1;
    $var: int64 b <- 3037000500;
    put_i64(mx + 1); put_nl();
    put_i64(mn - 1); put_nl();
    put_i64(mx * two); put_nl();
    put_i64(mn * m1); put_nl();
    put_i64(mx * mx); put_nl();
    put_i64(0 - mn); put_nl();
    put_i64(-mn); put_nl();
    put_i64(b * b); put_nl();
    put_i64(mn + mn); put_nl();
    put_i64(mx + mx); put_nl();
    put_i64(mn * mn); put_nl();
    put_i64(mn - mx); put_nl();
    $ret 0;
}
EOF
uawk 'BEGIN{ mx = "7fffffffffffffff"; mn = "8000000000000000"; one = u_from(1); two = u_from(2); m1 = "ffffffffffffffff"; b = u_from(3037000500)
 print u_sdec(u_add(mx, one)); print u_sdec(u_sub(mn, one)); print u_sdec(u_mul(mx, two)); print u_sdec(u_mul(mn, m1)); print u_sdec(u_mul(mx, mx))
 print u_sdec(u_neg(mn)); print u_sdec(u_neg(mn)); print u_sdec(u_mul(b, b)); print u_sdec(u_add(mn, mn)); print u_sdec(u_add(mx, mx)); print u_sdec(u_mul(mn, mn)); print u_sdec(u_sub(mn, mx)) }' > ops_wrap.out; echo 0 > ops_wrap.rc
# floor division table: expected from u_sixty_four.awk floor routine
{
    echo '#@lib itoa'
    echo '$fn:"row"(int64 a, int64 b) -> int64 {'
    echo '    put_i64(a // b); $sys_write(1, " ", 1); put_i64(a % b); put_nl();'
    echo '    $ret 0;'
    echo '}'
    echo '$fn:"main"(int64 argc, ptr argv) -> int64 {'
    for p in "7 2" "-7 2" "7 -2" "-7 -2" "6 3" "-6 3" "6 -3" "-6 -3" "0 5" "0 -5" "1 -1" "-1 1" "1 7" "-1 7" "1 -7" "-1 -7" "100 -7" "-100 7" "9223372036854775807 -1" "9223372036854775807 2" "-9223372036854775807 2" "9223372036854775807 -2" "5 9223372036854775807" "-5 9223372036854775807" "5 -9223372036854775807" "-5 -9223372036854775807"; do
        set -- $p
        echo "    row($1, $2);"
    done
    echo '    $ret 0;'
    echo '}'
} | prog ops_floordiv
uawk 'BEGIN{ n = split("7:2 -7:2 7:-2 -7:-2 6:3 -6:3 6:-3 -6:-3 0:5 0:-5 1:-1 -1:1 1:7 -1:7 1:-7 -1:-7 100:-7 -100:7 9223372036854775807:-1 9223372036854775807:2 -9223372036854775807:2 9223372036854775807:-2 5:9223372036854775807 -5:9223372036854775807 5:-9223372036854775807 -5:-9223372036854775807", P, " ")
 for (i = 1; i <= n; i++) { split(P[i], ab, ":"); u_sfloor(u_parse(ab[1]), u_parse(ab[2])); print u_sdec(U_Q) " " u_sdec(U_R) } }' > ops_floordiv.out; echo 0 > ops_floordiv.rc
# sanity of the generator itself against known identities (a = q*b + r, sign(r) = sign(b), |r| < |b|) so a wrong awk lib would be caught here
uawk 'BEGIN{ n = split("7:2 -7:2 7:-2 -7:-2 100:-7 -100:7 5:-9223372036854775807 -5:9223372036854775807", P, " ")
 for (i = 1; i <= n; i++) { split(P[i], ab, ":"); a = u_parse(ab[1]); b = u_parse(ab[2]); u_sfloor(a, b); if (u_add(u_mul(U_Q, b), U_R) != a) { print "gen.sh: floor identity failed for " P[i] > "/dev/stderr"; exit 1 } } }' || exit 1
prog ops_bitops <<'EOF'
#@lib hex
$fn:"row"(int64 a, int64 b) -> int64 {
    put_hex(a & b); $sys_write(1, " ", 1);
    put_hex(a | b); $sys_write(1, " ", 1);
    put_hex(a ^ b); $sys_write(1, " ", 1);
    put_hex(~a); $sys_write(1, " ", 1);
    put_hex(-a); $sys_write(1, "\n", 1);
    $ret 0;
}
$fn:"main"(int64 argc, ptr argv) -> int64 {
    row(0, 0);
    row(-1, 0);
    row(0xF0F0F0F0F0F0F0F0, 0x0FF00FF00FF00FF0);
    row(0x123456789ABCDEF0, -1);
    row(0x8000000000000000, 0x7FFFFFFFFFFFFFFF);
    row(255, 0x100);
    $ret 0;
}
EOF
uawk 'function row(a, b) { print u_and(a, b) " " u_or(a, b) " " u_xor(a, b) " " u_not(a) " " u_neg(a) }
BEGIN{ z = u_from(0); m1 = "ffffffffffffffff"; row(z, z); row(m1, z); row("f0f0f0f0f0f0f0f0", "0ff00ff00ff00ff0"); row("123456789abcdef0", m1); row("8000000000000000", "7fffffffffffffff"); row(u_from(255), u_from(256)) }' > ops_bitops.out; echo 0 > ops_bitops.rc
prog ops_unary <<'EOF'
#@lib itoa
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 x <- 5;
    $var: int64 z <- 0;
    put_i64(-x); put_nl();
    put_i64(- -x); put_nl();
    put_i64(~x); put_nl();
    put_i64(~~x); put_nl();
    put_i64(!x); put_nl();
    put_i64(!z); put_nl();
    put_i64(!!x); put_nl();
    put_i64(-(-(-x))); put_nl();
    put_i64(~-x); put_nl();
    put_i64(-~x); put_nl();
    put_i64(!-x); put_nl();
    put_i64(-z); put_nl();
    $ret 0;
}
EOF
# ~-5 = 4 ; -~5 = 6
want ops_unary 0 <<'EOF'
-5
5
-6
5
0
1
1
-5
4
6
0
0
EOF

# ============================================================ source-text forms
prog misc_comments <<'EOF'
# leading comment line
#@lib itoa
/? block comment before code ?/
$fn:"main"(int64 argc, ptr argv) -> int64 {   # trailing comment
    $var: int64 x <- 1 /? inline ?/ + /? another ?/ 2;
    /? multi
       line # with hash
       and "quote and / slash ? mark
    ?/
    x <- x * 10; # x == 30
    /? a / b ? c ?/
    put_i64(x); put_nl();
    $ret /? in return ?/ 0;
}
# comment at the very end with no newline after it
EOF
printf '30\n' > misc_comments.out; echo 0 > misc_comments.rc
prog misc_dense <<'EOF'
#@lib itoa
$fn:"add3"(int64 a,int64 b,int64 c)->int64{$ret a+b+c;}
$fn:"main"(int64 argc,ptr argv)->int64{$var:int64 x<-add3(1,2,3);$if(x==6){x<-x+1;}$else{x<-0;}$var:int64 i<-0;$while(i<3){x<-x*2;i<-i+1;}put_i64(x);put_nl();$ret 0;}
EOF
printf '56\n' > misc_dense.out; echo 0 > misc_dense.rc
cat > misc_tabs.vtra <<'EOF'
#@lib itoa
$fn:"main"(int64	argc,	ptr	argv)	->	int64	{
	$var:	int64	x	<-	4;
	$if	(x	==	4)	{
			x	<-	x	+	38;
	}
	put_i64(x);
	put_nl();
	$ret	0;
}
EOF
{ printf '# tabs and mixed whitespace\n'; } > /dev/null
awk -v L="$HERE/lib" '/^#@lib /{ f = L "/" $2 ".vt"; while ((getline l < f) > 0) print l; close(f); next } { print }' misc_tabs.vtra > misc_tabs.tmp && mv misc_tabs.tmp misc_tabs.vtra
printf '42\n' > misc_tabs.out; echo 0 > misc_tabs.rc
prog misc_crlf_src <<'EOF'
#@lib io
# comment
$fn:"main"(int64 argc, ptr argv) -> int64 {
    puts("crlf ok\n");
    /? block
       comment ?/
    $ret 0;
}
EOF
sed 's/$/\r/' misc_crlf_src.vtra > misc_crlf_src.tmp && mv misc_crlf_src.tmp misc_crlf_src.vtra
printf 'crlf ok\n' > misc_crlf_src.out; echo 0 > misc_crlf_src.rc
printf '$fn:"main"(int64 argc, ptr argv) -> int64 {\n    $ret 17;\n}' > misc_no_newline.vtra
: > misc_no_newline.out; echo 17 > misc_no_newline.rc
printf '$fn:"main"(int64 argc, ptr argv) -> int64 {\n    $ret 18;\n}\n# trailing comment without newline' > misc_comment_eof.vtra
: > misc_comment_eof.out; echo 18 > misc_comment_eof.rc
prog misc_utf_eight <<'EOF'
#@lib io
# commentaire en français: é à ü → ✓ 日本語
$fn:"main"(int64 argc, ptr argv) -> int64 {
    puts("héllo → ✓ 日本\n");
    /? bloc: ñ ?/
    $ret 0;
}
EOF
printf 'héllo → ✓ 日本\n' > misc_utf_eight.out; echo 0 > misc_utf_eight.rc
prog misc_hash_in_string <<'EOF'
#@lib io
$fn:"main"(int64 argc, ptr argv) -> int64 {
    puts("a # b /? c ?/ d // e <&s \n");   # real comment "with quotes"
    puts("#\n");
    puts("\"#\"\n");
    $ret 0;
}
EOF
printf 'a # b /? c ?/ d // e <&s \n#\n"#"\n' > misc_hash_in_string.out; echo 0 > misc_hash_in_string.rc
{
    echo '#@lib io'
    echo '#@lib itoa'
    printf '$fn:"main"(int64 argc, ptr argv) -> int64 {\n    put_i64(slen("'
    awk 'BEGIN{ for (i = 0; i < 1000; i++) printf "%c", 97 + i % 26 }'
    printf '")); put_nl();\n    $ret 0;\n}\n'
} | prog misc_long_string
printf '1000\n' > misc_long_string.out; echo 0 > misc_long_string.rc
{
    echo '#@lib io'
    echo '$fn:"main"(int64 argc, ptr argv) -> int64 {'
    k=0; while [ $k -lt 300 ]; do printf '    puts("s%d\\n");\n' $k; k=$((k+1)); done
    echo '    $ret 0;'
    echo '}'
} | prog misc_many_strings
awk 'BEGIN{ for (k = 0; k < 300; k++) print "s" k }' > misc_many_strings.out; echo 0 > misc_many_strings.rc
prog misc_ident_forms <<'EOF'
#@lib itoa
$fn:"_under"(int64 _a) -> int64 { $ret _a + 1; }
$fn:"fn"(int64 ret) -> int64 { $ret ret * 2; }
$fn:"if"(int64 while) -> int64 { $ret while + 100; }
$fn:"A_B_c9"(int64 X1) -> int64 { $ret X1 - 1; }
$fn:"loadx"(int64 load_u8x) -> int64 { $ret load_u8x; }
$fn:"abcdefghijklmnopqrstuvwxyzabcdefghijklmnopqrstuvwxyzabcdefgh"(int64 p) -> int64 { $ret p + 60; }
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 int <- 3;
    $var: int64 true_ <- 4;
    $var: int64 x__y <- 6;
    $var: int64 _ <- 7;
    put_i64(_under(1)); put_nl();
    put_i64(fn(21)); put_nl();
    put_i64(if(1)); put_nl();
    put_i64(A_B_c9(10)); put_nl();
    put_i64(loadx(9)); put_nl();
    put_i64(abcdefghijklmnopqrstuvwxyzabcdefghijklmnopqrstuvwxyzabcdefgh(1)); put_nl();
    put_i64(int + true_ + x__y + _); put_nl();
    $ret 0;
}
EOF
want misc_ident_forms 0 <<'EOF'
2
42
101
9
9
61
20
EOF
for nl in 60 200; do
    case $nl in 60) nlw=sixty ;; 200) nlw=two_hundred ;; esac
    {
        echo '#@lib itoa'
        echo '$fn:"main"(int64 argc, ptr argv) -> int64 {'
        k=0; while [ $k -lt $nl ]; do echo "    \$var: int64 v$k <- $k + 1;"; k=$((k+1)); done
        printf '    $var: int64 s <- 0'; k=0; while [ $k -lt $nl ]; do printf ' + v%d * %d' $k $((k % 7 + 1)); k=$((k+1)); done; echo ';'
        k=0; while [ $k -lt $nl ]; do echo "    v$k <- v$k + s;"; k=$((k+1)); done
        printf '    put_i64(s); put_nl();\n    put_i64(v0); put_nl();\n    put_i64(v%d); put_nl();\n' $((nl - 1))
        echo '    $ret 0;'
        echo '}'
    } | prog "misc_locals_$nlw"
    awk -v n=$nl 'BEGIN{ s = 0; for (k = 0; k < n; k++) s += (k + 1) * (k % 7 + 1); print s; print 1 + s; print n + s }' > "misc_locals_$nlw.out"; echo 0 > "misc_locals_$nlw.rc"
done
prog misc_empty_blocks <<'EOF'
#@lib itoa
$fn:"nop"() -> void { }
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $if (1) { } $else { }
    $if (0) { } $else { }
    $while (0) { }
    nop();
    put_i64(7); put_nl();
    $ret 0;
}
EOF
printf '7\n' > misc_empty_blocks.out; echo 0 > misc_empty_blocks.rc
prog misc_big_buf <<'EOF'
#@lib itoa
$buf[uint8:16777216] big;
$fn:"main"(int64 argc, ptr argv) -> int64 {
    store_u8(big, 1);
    store_u8(big + 16777215, 2);
    store_i64(big + 8000000, 12345);
    put_i64(load_u8(big) + load_u8(big + 16777215)); put_nl();
    put_i64(load_i64(big + 8000000)); put_nl();
    put_i64(load_u8(big + 5000000)); put_nl();
    $ret 0;
}
EOF
printf '3\n12345\n0\n' > misc_big_buf.out; echo 0 > misc_big_buf.rc
prog misc_stdout_big <<'EOF'
$buf[uint8:1048576] ob;
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: int64 i <- 0;
    $var: int64 off <- 0;
    $var: int64 w <- 0;
    $while (i < 1048576) { store_u8(ob + i, 65 + i % 26); i <- i + 1; }
    $while (off < 1048576) {
        w <- $sys_write(1, ob + off, 1048576 - off);
        $if (w <= 0) { $ret 1; }
        off <- off + w;
    }
    $ret 0;
}
EOF
awk 'BEGIN{ for (i = 0; i < 1048576; i++) printf "%c", 65 + i % 26 }' > misc_stdout_big.out; echo 0 > misc_stdout_big.rc
prog misc_uint_eight_vars <<'EOF'
#@lib itoa
$fn:"main"(int64 argc, ptr argv) -> int64 {
    $var: uint8 a <- 100;
    $var: uint8 b <- 55;
    $var: uint64 c <- 7;
    $var: ptr p <- 0;
    put_i64(a + b); put_nl();
    put_i64(c * c); put_nl();
    put_i64(p == 0); put_nl();
    $ret 0;
}
EOF
printf '155\n49\n1\n' > misc_uint_eight_vars.out; echo 0 > misc_uint_eight_vars.rc

# ============================================================ finish: every case needs .out and .rc
for f in *.vtra; do
    n=${f%.vtra}
    [ -f "$n.out" ] || { echo "gen.sh: missing $n.out" >&2; exit 1; }
    [ -f "$n.rc" ]  || { echo "gen.sh: missing $n.rc" >&2; exit 1; }
done
echo "gen.sh: $(ls ./*.vtra | wc -l) cases"
