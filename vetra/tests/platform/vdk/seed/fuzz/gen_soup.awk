# gen_soup.awk : random token soup (syntactically plausible fragments in random order, random whitespace). Variable: SEED.
BEGIN {
    srnd(SEED)
    NT = split("$fn $var $if $else $while $ret $break $continue $struct $buf $sys_write $sys_read $sys_open $sys_close $sys_mmap $sys_exit load_u8 load_i64 store_u8 store_i64 addr_of int64 uint64 uint8 ptr bool void main x y z f g S a b <- -> // % + - * & | ^ ~ ! && || == != < <= > >= <&s >&s ( ) { } [ ] ; , : . 0 1 42 0x10 0b11 123456789012345678901 \"s\" \"a\\n\" # /? ?/ true false __d__ $cls $stmac $import 1.5", T, " ")
    n = 5 + rnd(120)
    for (i = 0; i < n; i++) {
        t = T[rnd(NT) + 1]
        if (t == "#") { printf "# comment\n"; continue }
        printf "%s", t
        r = rnd(10)
        printf "%s", (r < 6) ? " " : (r < 8) ? "" : (r == 8) ? "\n" : "\t"
    }
    printf "\n"
}
