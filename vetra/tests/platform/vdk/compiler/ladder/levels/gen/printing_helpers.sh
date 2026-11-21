#!/bin/sh
# printing_helpers.sh : writes the Vetra-0 source of the printing helpers (put_i64, put_nl) that every generated program appends.
# Same routine as tests/platform/vdk/seed/end_to_end/lib/itoa.vt.
cat <<'HEOF'
$buf[uint8:32] numbuf;
$fn:"put_i64"(int64 v) -> int64 {
    $var: int64 i <- 31;
    $var: int64 neg <- 0;
    $var: int64 q <- 0;
    $var: int64 r <- 0;
    $if (v == 0) {
        store_u8(numbuf + 31, 48);
        $ret $sys_write(1, numbuf + 31, 1);
    }
    $if (v < 0) { neg <- 1; }
    $while (v != 0) {
        q <- v // 10;
        r <- v - q * 10;
        $if (neg == 1) {
            $if (r != 0) { q <- q + 1; r <- r - 10; }
            r <- 0 - r;
        }
        store_u8(numbuf + i, 48 + r);
        i <- i - 1;
        v <- q;
    }
    $if (neg == 1) { store_u8(numbuf + i, 45); i <- i - 1; }
    $ret $sys_write(1, numbuf + i + 1, 31 - i);
}
$fn:"put_nl"() -> int64 {
    $ret $sys_write(1, "\n", 1);
}
HEOF
