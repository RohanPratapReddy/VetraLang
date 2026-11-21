#!/bin/sh
# gen_seek_model.sh [--check] : property test of IoFile seek, tell, read, write and stream_len against an awk model of a file (positions, lengths and bytes), 400 operations
# from the fixed generator state 12345 (Park-Miller). The model follows POSIX lseek and write: a position past the end reads zero bytes and a write there extends the file, the gap
# reading as zero bytes (a hole). Writes: 3 bytes "xyz" at the position, a file that grows keeps the new bytes.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../support/platform/gen_lib.sh"
export LC_ALL=C
OUT=$HERE
if [ "${1:-}" = "--check" ]; then OUT=$(mktemp -d "${TMPDIR:-/tmp}/genseek.XXXXXX") || exit 99; trap 'rm -rf "$OUT"' EXIT; fi
gen_init seek_model "$OUT"
gen_import '$stdlib::io;'
gen_pre '$static: IoFile gf;
$buf[uint8:32] sbuf;
$fn:"seek_op"(int64 off, uint64 whence) -> int64 {
    $var: uint64 pos <- 0;
    $var: int64 st <- IoFile_seek(&gf, off, whence, &pos);
    $if (st < 0) { $ret st; }
    $ret pos as int64;
}
$fn:"read_op"(uint64 n) -> int64 {
    $var: int64 got <- IoFile_read(&gf, sbuf[0:n]);
    $var: int64 sum <- 0;
    $var: int64 i <- 0;
    $if (got < 0) { $ret got; }
    $while (i < got) { sum += sbuf[i as uint64] as int64; i += 1; }
    $ret got * 10000 + sum;
}
$fn:"write_op"() -> int64 {
    $var: int64 st <- IoFile_write_all(&gf, "xyz");
    $if (st < 0) { $ret st; }
    $ret IoFile_stream_position(&gf) as int64;
}
$fn:"len_op"() -> int64 {
    $var: uint64 len <- 0;
    $var: int64 st <- IoFile_stream_len(&gf, &len);
    $if (st < 0) { $ret st; }
    $ret len as int64;
}
$fn:"setup"() -> int64 {
    $var: IoFile w;
    $var: int64 st <- IoFile_open(&w, "seek_model.dat", IO_O_WRONLY | IO_O_CREAT | IO_O_TRUNC, 0x1A4);
    $if (st < 0) { $ret st; }
    st <- IoFile_write_all(&w, "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmn");
    IoFile_close(&w);
    $ret IoFile_open(&gf, "seek_model.dat", IO_O_RDWR, 0);
}'
gen_group property_model
gen_i setup "setup()" 0
awk -v seed=12345 '
function rnd(n) { seed = (seed * 16807) % 2147483647; return seed % n }
function ord(c,    i) { return index("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz xyz", c) }
BEGIN {
    content = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmn"; pos = 0
    for (k = 0; k < 256; k++) { ch = sprintf("%c", k); code[ch] = k }
    code["\001"] = 0
    for (i = 1; i <= 400; i++) {
        op = rnd(10)
        L = length(content)
        if (op <= 2) {            # seek set
            off = rnd(60) - 4; whence = 0; target = off
        } else if (op <= 4) {     # seek cur
            off = rnd(21) - 10; whence = 1; target = pos + off
        } else if (op == 5) {     # seek end
            off = rnd(15) - 10; whence = 2; target = L + off
        }
        if (op <= 5) {
            if (target < 0) want = -22
            else { pos = target; want = pos }
            printf "chk_i(\"op%d_seek\", seek_op(%d, %d), %d);\n", i, off, whence, want
        } else if (op <= 8) {     # read n
            n = rnd(16) + 1
            if (pos >= L) { cnt = 0; sum = 0 }
            else {
                cnt = n; if (pos + cnt > L) cnt = L - pos
                sum = 0; for (j = 1; j <= cnt; j++) sum += code[substr(content, pos + j, 1)]
                pos += cnt
            }
            printf "chk_i(\"op%d_read\", read_op(%d), %d);\n", i, n, cnt * 10000 + sum
        } else if (op == 9 && rnd(2) == 0) {   # write xyz
            if (pos > L) { for (k = L; k < pos; k++) content = content "\001"; L = length(content) }
            {
                content = substr(content, 1, pos) "xyz" substr(content, pos + 4)
                pos += 3; want = pos
            }
            printf "chk_i(\"op%d_write\", write_op(), %d);\n", i, want
        } else {
            printf "chk_i(\"op%d_len\", len_op(), %d);\n", i, length(content)
        }
    }
}' > "$OUT/seek_model.ops"
# the stream_len of a handle that wrote through a second descriptor sees the data only after it reached the file: IoFile_write goes straight to the kernel, so it does
while IFS= read -r line; do gen_check "$line"; done < "$OUT/seek_model.ops"
rm -f "$OUT/seek_model.ops"
gen_finish
if [ "${1:-}" = "--check" ]; then gen_compare seek_model "$OUT" "$HERE" || exit 1; echo "gen_seek_model: current"; fi
