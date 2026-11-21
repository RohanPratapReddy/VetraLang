#!/bin/sh
# gen_lines.sh [--check] : BufReader over a Cursor against awk: 60 random texts (fixed generator state 31337) of 0 to 6 lines with empty lines, CRLF endings and an optional
# unterminated last line, read through buffers of 1 to 13 bytes. Expected: the lines joined with '|' with the terminator removed (awk RS="\n", a trailing \r dropped), the
# line count, the byte total read through read_line (terminators included), and the result of skip_until and read_until on the same text.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../support/platform/gen_lib.sh"
export LC_ALL=C
command -v awk > /dev/null || { echo "SKIP(awk)"; exit 0; }
OUT=$HERE
if [ "${1:-}" = "--check" ]; then OUT=$(mktemp -d "${TMPDIR:-/tmp}/genlines.XXXXXX") || exit 99; trap 'rm -rf "$OUT"' EXIT; fi
gen_init buffered_lines "$OUT"
gen_import '$stdlib::io;'
gen_pre '$static: Cursor lc;
$static: BufReader lr;
$static: Reader lrd;
$buf[uint8:256] ltext;
$buf[uint8:16] lstore;
$buf[uint8:512] ljoin;
$buf[uint8:64] lline;
$fn:"l_open"(str text, uint64 cap) {
    $var: uint64 i <- 0;
    $while (i < text.len) { ltext[i] <- text[i]; i += 1; }
    Cursor_new(&lc, ltext[0:256], text.len, false);
    Reader_of_cursor(&lc, &lrd);
    BufReader_new(&lr, &lrd, lstore[0:cap]);
    $ret;
}
$fn:"l_lines"(str text, uint64 cap) -> str {
    $var: uint64 firstline <- 1;
    $var: uint64 n <- 0;
    $var: uint64 got <- 0;
    $var: uint64 w <- 0;
    $var: uint64 i <- 0;
    l_open(text, cap);
    $loop {
        BufReader_next_line(&lr, lline[0:64], &n, &got);
        $if (got == 0) { $break; }
        $if (firstline == 0) { ljoin[w] <- 124; w += 1; }
        firstline <- 0;
        i <- 0;
        $while (i < n) { ljoin[w] <- lline[i]; w += 1; i += 1; }
    }
    $ret ljoin[0:w];
}
$fn:"l_count"(str text, uint64 cap) -> int64 {
    $var: uint64 n <- 0;
    $var: uint64 got <- 0;
    $var: int64 lines <- 0;
    l_open(text, cap);
    $loop {
        BufReader_next_line(&lr, lline[0:64], &n, &got);
        $if (got == 0) { $break; }
        lines += 1;
    }
    $ret lines;
}
$fn:"l_bytes"(str text, uint64 cap) -> int64 {
    $var: uint64 n <- 0;
    $var: int64 total <- 0;
    l_open(text, cap);
    $loop {
        BufReader_read_line(&lr, lline[0:64], &n);
        $if (n == 0) { $break; }
        total += n as int64;
    }
    $ret total;
}
$fn:"l_skip"(str text, uint64 cap, uint64 delim) -> int64 {
    $var: uint64 skipped <- 0;
    l_open(text, cap);
    BufReader_skip_until(&lr, delim as uint8, &skipped);
    $ret skipped as int64;
}
$fn:"l_until"(str text, uint64 cap, uint64 delim) -> int64 {
    $var: uint64 n <- 0;
    $var: uint64 n2 <- 0;
    l_open(text, cap);
    BufReader_read_until(&lr, delim as uint8, lline[0:64], &n);
    BufReader_read_until(&lr, delim as uint8, lline[0:64], &n2);
    $ret (n as int64) * 1000 + (n2 as int64);
}'
gen_group lines_against_awk
awk -v seed=31337 '
function rnd(n) { seed = (seed * 16807) % 2147483647; return seed % n }
BEGIN {
    for (t = 1; t <= 60; t++) {
        nl = rnd(7); text = ""
        for (l = 1; l <= nl; l++) {
            len = rnd(9); s = ""
            for (k = 0; k < len; k++) s = s sprintf("%c", 97 + rnd(26))
            if (rnd(4) == 0) s = s "\\r"
            text = text s "\\n"
        }
        if (rnd(3) == 0) { len = rnd(6) + 1; s = ""; for (k = 0; k < len; k++) s = s sprintf("%c", 97 + rnd(26)); text = text s }
        cap = rnd(13) + 1
        print t "|" cap "|" text
    }
}' > "$OUT/lines.cases"
while IFS='|' read -r t cap text; do
    real=$(printf "${text}x"); real=${real%x}
    term=0; case $real in *'
') term=1 ;; esac
    exp_join=$(printf '%s' "$real" | awk -v term="$term" 'BEGIN { RS = "\n"; ORS = "" } { lines[NR] = $0 } END { for (i = 1; i <= NR; i++) { line = lines[i]; if (i < NR || term == 1) sub(/\r$/, "", line); if (i > 1) printf "|"; printf "%s", line } }')
    # awk drops the final empty record: a text that ends in \n has NR lines; one that does not has NR lines too (last unterminated)
    cnt=$(printf '%s' "$real" | awk 'END { print NR }')
    bytes=$(printf '%s' "$real" | wc -c | tr -d ' ')
    lit=$(gen_lit "$real")
    gen_s "t${t}_lines_cap$cap" "l_lines($lit, $cap)" "$exp_join"
    gen_i "t${t}_count" "l_count($lit, $cap)" "$cnt"
    gen_i "t${t}_bytes" "l_bytes($lit, $cap)" "$bytes"
done < "$OUT/lines.cases"
gen_group delimiters_against_awk
while IFS='|' read -r t cap text; do
    real=$(printf "${text}x"); real=${real%x}
    lit=$(gen_lit "$real")
    # skip_until 'e': bytes up to and including the first e, or all bytes when absent
    skipw=$(printf '%s' "$real" | awk 'BEGIN { RS = "\001" } { i = index($0, "e"); if (i == 0) print length($0); else print i }')
    [ -n "$real" ] || skipw=0
    # read_until 'e' twice: lengths of the first two e-terminated pieces (the last piece may end at the end of input)
    pieces=$(printf '%s' "$real" | awk 'BEGIN { RS = "\001" } { s = $0; p1 = index(s, "e"); if (p1 == 0) { a = length(s); b = 0 } else { a = p1; rest = substr(s, p1 + 1); p2 = index(rest, "e"); b = (p2 == 0) ? length(rest) : p2 } print a * 1000 + b }')
    [ -n "$real" ] || pieces=0
    gen_i "t${t}_skip_until_e" "l_skip($lit, $cap, 101)" "$skipw"
    gen_i "t${t}_read_until_e_twice" "l_until($lit, $cap, 101)" "$pieces"
done < "$OUT/lines.cases"
rm -f "$OUT/lines.cases"
gen_finish
if [ "${1:-}" = "--check" ]; then gen_compare buffered_lines "$OUT" "$HERE" || exit 1; echo "gen_lines: current"; fi
