#!/bin/sh
# gen_cursor_model.sh [--check] : property test of Cursor (BytesIO of std-io-library section 6) against an awk model of a bounded byte stream, 500 operations from the fixed
# generator state 777. Model: positions may pass the end, a write past the end zero fills the gap, a write stops at the capacity (24 bytes, a short count, 0 when full), truncate
# shrinks or zero extends up to the capacity (ENOSPC beyond), a negative seek target is EINVAL, every read returns the bytes up to the end.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../support/platform/gen_lib.sh"
export LC_ALL=C
OUT=$HERE
if [ "${1:-}" = "--check" ]; then OUT=$(mktemp -d "${TMPDIR:-/tmp}/gencur.XXXXXX") || exit 99; trap 'rm -rf "$OUT"' EXIT; fi
gen_init cursor_model "$OUT"
gen_import '$stdlib::io;'
gen_pre '$static: Cursor gc;
$buf[uint8:24] cstore;
$buf[uint8:16] cbuf;
$fn:"c_seek"(int64 off, uint64 whence) -> int64 {
    $var: uint64 pos <- 0;
    $var: int64 st <- Cursor_seek(&gc, off, whence, &pos);
    $if (st < 0) { $ret st; }
    $ret pos as int64;
}
$fn:"c_read"(uint64 n) -> int64 {
    $var: int64 got <- Cursor_read(&gc, cbuf[0:n]);
    $var: int64 sum <- 0;
    $var: int64 i <- 0;
    $while (i < got) { sum += cbuf[i as uint64] as int64; i += 1; }
    $ret got * 10000 + sum;
}
$fn:"c_write"(uint64 k) -> int64 {
    $var: str src <- "abcdefgh";
    $ret Cursor_write(&gc, src[0:k]);
}
$fn:"c_trunc"(uint64 size) -> int64 { $ret Cursor_truncate(&gc, size); }
$fn:"c_value"() -> int64 {
    $var: str v <- Cursor_getvalue(&gc);
    $var: int64 sum <- 0;
    $var: uint64 i <- 0;
    $while (i < v.len) { sum += v[i] as int64; i += 1; }
    $ret (v.len as int64) * 100000 + sum;
}
$fn:"c_setup"() -> int64 {
    $var: str init <- "0123456789";
    $var: uint64 i <- 0;
    $while (i < 10) { cstore[i] <- init[i]; i += 1; }
    Cursor_new(&gc, cstore[0:24], 10, true);
    $ret 0;
}'
gen_group property_model
gen_i setup "c_setup()" 0
awk -v seed=777 '
function rnd(n) { seed = (seed * 16807) % 2147483647; return seed % n }
BEGIN {
    for (k = 0; k < 10; k++) b[k] = 48 + k
    len = 10; pos = 0; cap = 24
    for (i = 1; i <= 500; i++) {
        op = rnd(10)
        if (op <= 2) {
            off = rnd(34) - 3; whence = 0; target = off
        } else if (op == 3) { off = rnd(21) - 10; whence = 1; target = pos + off }
        else if (op == 4) { off = rnd(15) - 8; whence = 2; target = len + off }
        if (op <= 4) {
            if (target < 0) want = -22; else { pos = target; want = pos }
            printf "chk_i(\"op%d_seek\", c_seek(%d, %d), %d);\n", i, off, whence, want
        } else if (op <= 6) {
            n = rnd(12) + 1; cnt = 0; sum = 0
            if (pos < len) { cnt = n; if (pos + cnt > len) cnt = len - pos; for (j = 0; j < cnt; j++) sum += b[pos + j]; pos += cnt }
            printf "chk_i(\"op%d_read\", c_read(%d), %d);\n", i, n, cnt * 10000 + sum
        } else if (op <= 8) {
            k = rnd(8) + 1
            if (pos >= cap) take = 0
            else { take = k; if (take > cap - pos) take = cap - pos
                for (j = len; j < pos; j++) b[j] = 0
                if (len < pos) len = pos
                for (j = 0; j < take; j++) b[pos + j] = 97 + j
                pos += take; if (pos > len) len = pos }
            printf "chk_i(\"op%d_write\", c_write(%d), %d);\n", i, k, take
        } else if (rnd(2) == 0) {
            sz = rnd(29)
            if (sz > cap) want = -28
            else { for (j = len; j < sz; j++) b[j] = 0; len = sz; want = 0 }
            printf "chk_i(\"op%d_truncate\", c_trunc(%d), %d);\n", i, sz, want
        } else {
            sum = 0; for (j = 0; j < len; j++) sum += b[j]
            printf "chk_i(\"op%d_value\", c_value(), %d);\n", i, len * 100000 + sum
        }
    }
}' > "$OUT/cursor_model.ops"
while IFS= read -r line; do gen_check "$line"; done < "$OUT/cursor_model.ops"
rm -f "$OUT/cursor_model.ops"
gen_finish
if [ "${1:-}" = "--check" ]; then gen_compare cursor_model "$OUT" "$HERE" || exit 1; echo "gen_cursor_model: current"; fi
