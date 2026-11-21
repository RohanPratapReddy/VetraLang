#!/bin/sh
# gen/library_format.sh : writes the cases of the category library_format (flat files in cases/library_format/, committed): programs that
# import $bt::fmt, drive a Fmt over a fixed region and write to a descriptor. Expected output and status come from the host printf, seq and
# awk (never from a compiler). Usage: sh library_format.sh [CASEDIR]  (default ../cases)   REGEN_CHECK=1: regenerate into a scratch
# directory, fail when the committed files differ.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
OUT=${1:-$HERE/../cases}
if [ -n "${REGEN_CHECK:-}" ]; then
    SCR=$(mktemp -d "${TMPDIR:-/tmp}/genfmt.XXXXXX") || exit 99
    trap 'rm -rf "$SCR"' EXIT
    mkdir -p "$SCR/library_format"
    REGEN_CHECK= sh "$0" "$SCR" || exit 1
    for f in "$SCR/library_format"/*; do cmp -s "$f" "$OUT/library_format/$(basename "$f")" || { echo "gen/library_format.sh: $(basename "$f") differs" >&2; exit 1; }; done
    n1=$(ls "$SCR/library_format" | wc -l); n2=$(ls "$OUT/library_format" | grep -v '^CATEGORY$' | wc -l)
    [ "$n1" -eq "$n2" ] || { echo "gen/library_format.sh: the committed case count differs ($n2, generated $n1)" >&2; exit 1; }
    exit 0
fi
D=$OUT/library_format
mkdir -p "$D"
T=$(mktemp -d "${TMPDIR:-/tmp}/genfmtw.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT

PRE='$import: $bt::fmt;

$buf[uint8:4096] t_store;
$buf[uint8:4096] t_other;
$buf[uint8:16384] t_text;
'

# mkcase NAME [RC [ERRFILE]] : the main part is read from stdin, the expected output is the file $T/e (absent: none expected)
mkcase() {
    name=$1; rc=${2:-}; errf=${3:-}
    { printf '%s\n' "$PRE"; cat; } > "$D/$name.vtra"
    printf '%s\n' '--root bt=../../../../../../../../platform/vdk/lib' > "$D/$name.flags"
    [ -f "$T/e" ] && cp "$T/e" "$D/$name.out"
    [ -n "$rc" ] && printf '%s\n' "$rc" > "$D/$name.rc"
    [ -n "$errf" ] && cp "$errf" "$D/$name.err"
    rm -f "$T/e"
    return 0
}

# one_value NAME OP CAP ARG EXPECTED_TEXT : fmt_OP(&f, ARG) then a line feed, region CAP
one_value() {
    printf '%s\n' "$5" > "$T/e"
    mkcase "$1" <<EOF
\$fn:"main"() -> int64 {
    \$var: Fmt f;
    fmt_init(&f, t_store, $3, 1);
    fmt_$2(&f, $4);
    fmt_nl(&f);
    \$ret fmt_flush(&f);
}
EOF
}

# ---- decimal of unsigned values: label, value
while read -r label v; do
    [ -n "$label" ] || continue
    one_value "u64_of_$label" u64 64 "$v" "$(printf '%u' "$v")"
done <<'EOF'
zero 0
one 1
nine 9
ten 10
ninety_nine 99
hundred 100
byte_maximum 255
byte_overflow 256
sixteen_bit_maximum 65535
sixteen_bit_overflow 65536
thirty_two_bit_maximum 4294967295
thirty_two_bit_overflow 4294967296
signed_maximum 9223372036854775807
signed_overflow 9223372036854775808
twenty_digits 12345678901234567890
unsigned_maximum_minus_one 18446744073709551614
unsigned_maximum 18446744073709551615
EOF

# ---- decimal of signed values: label, source expression, value
while read -r label src v; do
    [ -n "$label" ] || continue
    one_value "i64_of_$label" i64 64 "$src" "$(printf '%d' "$v")"
done <<'EOF'
zero 0 0
one 1 1
minus_one -1 -1
nine 9 9
minus_nine -9 -9
minus_ten -10 -10
minus_hundred -100 -100
thirty_two_bit_maximum 2147483647 2147483647
thirty_two_bit_minimum -2147483648 -2147483648
thirty_two_bit_overflow 4294967296 4294967296
signed_maximum 9223372036854775807 9223372036854775807
signed_minimum_plus_one -9223372036854775807 -9223372036854775807
signed_minimum -9223372036854775807-1 -9223372036854775808
EOF

# ---- hexadecimal: label, value
while read -r label v; do
    [ -n "$label" ] || continue
    one_value "hex_of_$label" hex 64 "$v" "$(printf '%x' "$v")"
done <<'EOF'
zero 0
one 1
nine 9
ten 10
fifteen 15
sixteen 16
byte_maximum 255
byte_overflow 256
twelve_bit_maximum 4095
sixteen_bit_maximum 65535
thirty_two_bit_maximum 4294967295
thirty_two_bit_overflow 4294967296
signed_maximum 9223372036854775807
signed_overflow 9223372036854775808
unsigned_maximum 18446744073709551615
dead_beef 3735928559
leading_zero_nibbles_are_dropped 81985529216486895
EOF

# ---- the same values through a region that is smaller than the text of most of them
printf '0\n1\n9\n10\n99\n100\n255\n256\n65535\n65536\n4294967295\n4294967296\n9223372036854775807\n9223372036854775808\n12345678901234567890\n18446744073709551614\n18446744073709551615\n' > "$T/e"
mkcase decimal_of_every_unsigned_boundary_through_a_five_byte_region <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    fmt_init(&f, t_store, 5, 1);
    fmt_u64(&f, 0); fmt_nl(&f);
    fmt_u64(&f, 1); fmt_nl(&f);
    fmt_u64(&f, 9); fmt_nl(&f);
    fmt_u64(&f, 10); fmt_nl(&f);
    fmt_u64(&f, 99); fmt_nl(&f);
    fmt_u64(&f, 100); fmt_nl(&f);
    fmt_u64(&f, 255); fmt_nl(&f);
    fmt_u64(&f, 256); fmt_nl(&f);
    fmt_u64(&f, 65535); fmt_nl(&f);
    fmt_u64(&f, 65536); fmt_nl(&f);
    fmt_u64(&f, 4294967295); fmt_nl(&f);
    fmt_u64(&f, 4294967296); fmt_nl(&f);
    fmt_u64(&f, 9223372036854775807); fmt_nl(&f);
    fmt_u64(&f, 9223372036854775808); fmt_nl(&f);
    fmt_u64(&f, 12345678901234567890); fmt_nl(&f);
    fmt_u64(&f, 18446744073709551614); fmt_nl(&f);
    fmt_u64(&f, 18446744073709551615); fmt_nl(&f);
    $ret fmt_flush(&f);
}
EOF
{ for v in 0 1 -1 9 -9 10 -10 2147483647 -2147483648 4294967296 9223372036854775807 -9223372036854775807 -9223372036854775808; do printf '%d\n' "$v"; done; } > "$T/e"
mkcase decimal_of_every_signed_boundary_through_a_three_byte_region <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    fmt_init(&f, t_store, 3, 1);
    fmt_i64(&f, 0); fmt_nl(&f);
    fmt_i64(&f, 1); fmt_nl(&f);
    fmt_i64(&f, -1); fmt_nl(&f);
    fmt_i64(&f, 9); fmt_nl(&f);
    fmt_i64(&f, -9); fmt_nl(&f);
    fmt_i64(&f, 10); fmt_nl(&f);
    fmt_i64(&f, -10); fmt_nl(&f);
    fmt_i64(&f, 2147483647); fmt_nl(&f);
    fmt_i64(&f, -2147483648); fmt_nl(&f);
    fmt_i64(&f, 4294967296); fmt_nl(&f);
    fmt_i64(&f, 9223372036854775807); fmt_nl(&f);
    fmt_i64(&f, -9223372036854775807); fmt_nl(&f);
    fmt_i64(&f, -9223372036854775807 - 1); fmt_nl(&f);
    $ret fmt_flush(&f);
}
EOF
{ for v in 0 1 10 15 16 255 256 4095 65535 4294967295 4294967296 9223372036854775807 9223372036854775808 18446744073709551615; do printf '%x\n' "$v"; done; } > "$T/e"
mkcase hexadecimal_of_every_boundary_through_a_seven_byte_region <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    fmt_init(&f, t_store, 7, 1);
    fmt_hex(&f, 0); fmt_nl(&f);
    fmt_hex(&f, 1); fmt_nl(&f);
    fmt_hex(&f, 10); fmt_nl(&f);
    fmt_hex(&f, 15); fmt_nl(&f);
    fmt_hex(&f, 16); fmt_nl(&f);
    fmt_hex(&f, 255); fmt_nl(&f);
    fmt_hex(&f, 256); fmt_nl(&f);
    fmt_hex(&f, 4095); fmt_nl(&f);
    fmt_hex(&f, 65535); fmt_nl(&f);
    fmt_hex(&f, 4294967295); fmt_nl(&f);
    fmt_hex(&f, 4294967296); fmt_nl(&f);
    fmt_hex(&f, 9223372036854775807); fmt_nl(&f);
    fmt_hex(&f, 9223372036854775808); fmt_nl(&f);
    fmt_hex(&f, 18446744073709551615); fmt_nl(&f);
    $ret fmt_flush(&f);
}
EOF

# ---- loops: sequences compared with seq and printf
seq 0 2999 > "$T/e"
mkcase decimal_of_three_thousand_consecutive_values_through_a_small_region <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    $var: uint64 i <- 0;
    fmt_init(&f, t_store, 64, 1);
    $while (i < 3000) {
        fmt_u64(&f, i);
        fmt_nl(&f);
        i += 1;
    }
    $ret fmt_flush(&f);
}
EOF
seq -1500 1500 > "$T/e"
mkcase signed_decimal_across_zero_through_a_small_region <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    $var: int64 i <- -1500;
    fmt_init(&f, t_store, 33, 1);
    $while (i <= 1500) {
        fmt_i64(&f, i);
        fmt_nl(&f);
        i += 1;
    }
    $ret fmt_flush(&f);
}
EOF
awk 'BEGIN { for (i = 0; i < 4096; i++) printf "%x\n", i }' > "$T/e"
mkcase hexadecimal_of_every_twelve_bit_value <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    $var: uint64 i <- 0;
    fmt_init(&f, t_store, 128, 1);
    $while (i < 4096) {
        fmt_hex(&f, i);
        fmt_nl(&f);
        i += 1;
    }
    $ret fmt_flush(&f);
}
EOF
{ v=1; k=0; while [ $k -lt 20 ]; do printf '%s\n' "$v"; v=$(awk -v v="$v" 'BEGIN { printf "%s0", v }'); k=$((k + 1)); done; } > "$T/e"
mkcase decimal_of_every_power_of_ten_that_fits <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    $var: uint64 v <- 1;
    $var: uint64 k <- 0;
    fmt_init(&f, t_store, 64, 1);
    $while (k < 20) {
        fmt_u64(&f, v);
        fmt_nl(&f);
        v <- v * 10;
        k += 1;
    }
    $ret fmt_flush(&f);
}
EOF
{ k=0; while [ $k -lt 64 ]; do printf '%x\n' $((1 << k)); k=$((k + 1)); done; } > "$T/e"
mkcase hexadecimal_of_every_power_of_two <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    $var: uint64 v <- 1;
    $var: uint64 k <- 0;
    fmt_init(&f, t_store, 64, 1);
    $while (k < 64) {
        fmt_hex(&f, v);
        fmt_nl(&f);
        v <- v <&s 1;
        k += 1;
    }
    $ret fmt_flush(&f);
}
EOF
{ k=0; while [ $k -lt 64 ]; do printf '%d\n' $((1 << k)); k=$((k + 1)); done; } > "$T/e"
mkcase signed_decimal_of_every_power_of_two_including_the_sign_bit <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    $var: int64 v <- 1;
    $var: uint64 k <- 0;
    fmt_init(&f, t_store, 64, 1);
    $while (k < 64) {
        fmt_i64(&f, v);
        fmt_nl(&f);
        v <- v <&s 1;
        k += 1;
    }
    $ret fmt_flush(&f);
}
EOF

# ---- the other appenders
printf '\n' > "$T/e"
mkcase line_feed_alone <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    fmt_init(&f, t_store, 16, 1);
    fmt_nl(&f);
    $ret fmt_flush(&f);
}
EOF
printf '\n\n\n' > "$T/e"
mkcase line_feed_equals_the_byte_ten <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    fmt_init(&f, t_store, 16, 1);
    fmt_byte(&f, 10);
    fmt_nl(&f);
    fmt_byte(&f, '\n' as uint8);
    $ret fmt_flush(&f);
}
EOF
awk 'BEGIN { for (i = 0; i < 256; i++) printf "\\%03o", i }' > "$T/oct"
printf "$(cat "$T/oct")" > "$T/e"
mkcase every_byte_value_is_written_verbatim <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    $var: uint64 i <- 0;
    fmt_init(&f, t_store, 100, 1);
    $while (i < 256) {
        fmt_byte(&f, i as uint8);
        i += 1;
    }
    $ret fmt_flush(&f);
}
EOF
printf 'a\000b\000\000c\n' > "$T/e"
mkcase string_with_embedded_zero_bytes <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    fmt_init(&f, t_store, 16, 1);
    fmt_str(&f, b"a\0b\0\0c");
    fmt_nl(&f);
    $ret fmt_flush(&f);
}
EOF
: > "$T/e"
mkcase empty_string_writes_nothing <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    fmt_init(&f, t_store, 16, 1);
    fmt_str(&f, "");
    fmt_str(&f, t_text[0:0]);
    $ret fmt_flush(&f);
}
EOF
printf 'caf\303\251 \342\202\254 \360\237\230\200\n' > "$T/e"
mkcase utf8_bytes_pass_through_unchanged <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    fmt_init(&f, t_store, 4, 1);
    fmt_str(&f, "caf\u{e9} \u{20ac} \u{1f600}");
    fmt_nl(&f);
    $ret fmt_flush(&f);
}
EOF
printf 'n=42 s=-7 h=ff b=Z t="x"\n' > "$T/e"
mkcase mixed_line_of_all_appenders_in_a_large_region <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    fmt_init(&f, t_store, 4096, 1);
    fmt_str(&f, "n=");
    fmt_u64(&f, 42);
    fmt_str(&f, " s=");
    fmt_i64(&f, -7);
    fmt_str(&f, " h=");
    fmt_hex(&f, 255);
    fmt_str(&f, " b=");
    fmt_byte(&f, 'Z' as uint8);
    fmt_str(&f, " t=\"x\"");
    fmt_nl(&f);
    $ret fmt_flush(&f);
}
EOF
# the same line through regions of every small size (the bytes must not depend on the region)
for pair in "one 1" "two 2" "three 3" "four 4" "five 5" "six 6" "seven 7" "eight 8" "nine 9" "sixteen 16" "seventeen 17" "thirty_one 31"; do
    set -- $pair
    printf 'n=42 s=-7 h=ff b=Z t="x"\n' > "$T/e"
    mkcase "mixed_line_through_a_region_of_$1_bytes" <<EOF
\$fn:"main"() -> int64 {
    \$var: Fmt f;
    fmt_init(&f, t_store, $2, 1);
    fmt_str(&f, "n=");
    fmt_u64(&f, 42);
    fmt_str(&f, " s=");
    fmt_i64(&f, -7);
    fmt_str(&f, " h=");
    fmt_hex(&f, 255);
    fmt_str(&f, " b=");
    fmt_byte(&f, 'Z' as uint8);
    fmt_str(&f, " t=\"x\"");
    fmt_nl(&f);
    \$ret fmt_flush(&f);
}
EOF
done

# ---- the flush policy, observed through a second Fmt on the same descriptor (the order of the writes shows when a flush happened)
printf 'Xabcd' > "$T/e"
mkcase a_region_filled_exactly_is_not_flushed <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    $var: Fmt g;
    fmt_init(&f, t_store, 4, 1);
    fmt_init(&g, t_other, 100, 1);
    fmt_str(&f, "abcd");
    fmt_str(&g, "X");
    fmt_flush(&g);
    $ret fmt_flush(&f);
}
EOF
printf 'abcdXe' > "$T/e"
mkcase one_byte_beyond_the_region_flushes_the_pending_text_first <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    $var: Fmt g;
    fmt_init(&f, t_store, 4, 1);
    fmt_init(&g, t_other, 100, 1);
    fmt_str(&f, "abcd");
    fmt_byte(&f, 'e' as uint8);
    fmt_str(&g, "X");
    fmt_flush(&g);
    $ret fmt_flush(&f);
}
EOF
printf 'abcdeX' > "$T/e"
mkcase a_string_longer_than_the_region_is_written_directly <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    $var: Fmt g;
    fmt_init(&f, t_store, 4, 1);
    fmt_init(&g, t_other, 100, 1);
    fmt_str(&f, "abcde");
    fmt_str(&g, "X");
    fmt_flush(&g);
    $ret fmt_flush(&f);
}
EOF
printf 'abcdefghX' > "$T/e"
mkcase a_long_string_flushes_the_pending_text_before_it_goes_out <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    $var: Fmt g;
    fmt_init(&f, t_store, 4, 1);
    fmt_init(&g, t_other, 100, 1);
    fmt_str(&f, "ab");
    fmt_str(&f, "cdefgh");
    fmt_str(&g, "X");
    fmt_flush(&g);
    $ret fmt_flush(&f);
}
EOF
printf 'abXcdef' > "$T/e"
mkcase a_string_that_fits_after_the_flush_is_buffered <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    $var: Fmt g;
    fmt_init(&f, t_store, 4, 1);
    fmt_init(&g, t_other, 100, 1);
    fmt_str(&f, "ab");
    fmt_str(&f, "cdef");
    fmt_str(&g, "X");
    fmt_flush(&g);
    $ret fmt_flush(&f);
}
EOF
printf 'XY' > "$T/e"
mkcase text_stays_buffered_until_the_flush <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    $var: Fmt g;
    fmt_init(&f, t_store, 4096, 1);
    fmt_init(&g, t_other, 4096, 1);
    fmt_str(&f, "Y");
    fmt_str(&g, "X");
    fmt_flush(&g);
    $ret fmt_flush(&f);
}
EOF
printf 'AB12' > "$T/e"
mkcase two_formatters_write_in_the_order_of_their_flushes <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    $var: Fmt g;
    fmt_init(&f, t_store, 4096, 1);
    fmt_init(&g, t_other, 4096, 1);
    fmt_str(&f, "12");
    fmt_str(&g, "AB");
    fmt_flush(&g);
    fmt_flush(&f);
    $ret 0;
}
EOF
printf '0\n0\n' > "$T/e"
mkcase flush_of_an_empty_formatter_returns_zero_and_writes_nothing_more <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    $var: Fmt g;
    fmt_init(&f, t_store, 8, 1);
    fmt_init(&g, t_other, 100, 1);
    fmt_i64(&g, fmt_flush(&f));
    fmt_nl(&g);
    fmt_i64(&g, fmt_flush(&f));
    fmt_nl(&g);
    $ret fmt_flush(&g);
}
EOF
printf 'abc3\n0\n' > "$T/e"
mkcase pending_length_is_visible_and_flush_resets_it <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    $var: Fmt g;
    fmt_init(&f, t_store, 8, 1);
    fmt_init(&g, t_other, 100, 1);
    fmt_str(&f, "abc");
    fmt_flush(&f);
    fmt_u64(&g, 3);
    fmt_nl(&g);
    fmt_u64(&g, f.len);
    fmt_nl(&g);
    $ret fmt_flush(&g);
}
EOF
printf '3\n' > "$T/e"
mkcase pending_length_counts_the_buffered_bytes <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    $var: Fmt g;
    fmt_init(&f, t_store, 8, 1);
    fmt_init(&g, t_other, 100, 1);
    fmt_str(&f, "abc");
    fmt_u64(&g, f.len);
    fmt_nl(&g);
    fmt_flush(&g);
    $ret 0;
}
EOF
mkcase unflushed_text_is_never_written 3 <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    fmt_init(&f, t_store, 8, 1);
    fmt_str(&f, "abc");
    $ret f.len as int64;
}
EOF
printf 'X' > "$T/e"
mkcase init_again_drops_the_pending_text <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    fmt_init(&f, t_store, 8, 1);
    fmt_str(&f, "lost");
    fmt_init(&f, t_store, 8, 1);
    fmt_str(&f, "X");
    $ret fmt_flush(&f);
}
EOF
printf 'to a: A\nto b: B\n' > "$T/e"
mkcase init_again_retargets_the_region_and_descriptor <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    fmt_init(&f, t_store, 8, 1);
    fmt_str(&f, "to a: A\n");
    fmt_flush(&f);
    fmt_init(&f, t_other, 8, 1);
    fmt_str(&f, "to b: B\n");
    $ret fmt_flush(&f);
}
EOF
printf 'abcdefgh\nabcdefghi\n' > "$T/e"
mkcase a_region_inside_a_larger_buffer_is_respected <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    $var: uint64 i <- 0;
    $while (i < 16) {
        t_store[i] <- 'Q';
        i += 1;
    }
    fmt_init(&f, t_store + 4, 8, 1);
    fmt_str(&f, "abcdefgh");
    fmt_nl(&f);
    fmt_str(&f, "abcdefghi");
    fmt_nl(&f);
    fmt_flush(&f);
    $if (t_store[3] != 'Q' || t_store[12] != 'Q') {
        $ret 1;
    }
    $ret 0;
}
EOF

# ---- region sizes at the edge
printf 'abc\n12\n-5\nff\n' > "$T/e"
mkcase a_region_of_zero_bytes_writes_everything_directly <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    fmt_init(&f, t_store, 0, 1);
    fmt_str(&f, "abc");
    fmt_nl(&f);
    fmt_u64(&f, 12);
    fmt_nl(&f);
    fmt_i64(&f, -5);
    fmt_nl(&f);
    fmt_hex(&f, 255);
    fmt_nl(&f);
    $ret fmt_flush(&f);
}
EOF
printf 'abcde\n' > "$T/e"
mkcase a_region_of_one_byte_holds_one_byte_at_a_time <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    fmt_init(&f, t_store, 1, 1);
    fmt_byte(&f, 'a' as uint8);
    fmt_byte(&f, 'b' as uint8);
    fmt_str(&f, "c");
    fmt_str(&f, "de");
    fmt_nl(&f);
    $ret fmt_flush(&f);
}
EOF
# strings around the size of the region: lengths 63, 64, 65, 127, 128, 129 over a region of 64 bytes, and a long one
for n in 0 1 63 64 65 127 128 129 4095 4096 4097 10000; do
    case $n in
        0) label=empty ;; 1) label=one_byte ;; 63) label=just_below_the_region ;; 64) label=exactly_the_region ;; 65) label=just_above_the_region ;;
        127) label=just_below_twice_the_region ;; 128) label=exactly_twice_the_region ;; 129) label=just_above_twice_the_region ;;
        4095) label=just_below_the_large_buffer ;; 4096) label=exactly_the_large_buffer ;; 4097) label=just_above_the_large_buffer ;; 10000) label=ten_thousand_bytes ;;
    esac
    awk -v n="$n" 'BEGIN { for (i = 0; i < n; i++) printf "%c", 97 + i % 26; printf "\n" }' > "$T/e"
    mkcase "string_of_the_size_$label" <<EOF
\$fn:"main"() -> int64 {
    \$var: Fmt f;
    \$var: uint64 i <- 0;
    fmt_init(&f, t_store, 64, 1);
    \$while (i < $n) {
        t_text[i] <- ('a' + (i % 26)) as uint8;
        i += 1;
    }
    fmt_str(&f, t_text[0:$n]);
    fmt_nl(&f);
    \$ret fmt_flush(&f);
}
EOF
done
awk 'BEGIN { for (i = 0; i < 400; i++) printf "ab" }' > "$T/e"
mkcase repeated_short_strings_through_a_region_of_seven_bytes <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    $var: uint64 i <- 0;
    fmt_init(&f, t_store, 7, 1);
    $while (i < 400) {
        fmt_str(&f, "ab");
        i += 1;
    }
    $ret fmt_flush(&f);
}
EOF
awk 'BEGIN { for (i = 0; i < 300; i++) printf "%d:%x,", i * 7919, i * 7919 }' > "$T/e"
mkcase interleaved_decimal_and_hexadecimal_through_a_region_of_eleven_bytes <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    $var: uint64 i <- 0;
    fmt_init(&f, t_store, 11, 1);
    $while (i < 300) {
        fmt_u64(&f, i * 7919);
        fmt_byte(&f, ':' as uint8);
        fmt_hex(&f, i * 7919);
        fmt_byte(&f, ',' as uint8);
        i += 1;
    }
    $ret fmt_flush(&f);
}
EOF

# ---- other descriptors and failures
printf 'to the error stream\n' > "$T/errtext"
mkcase text_to_descriptor_two_goes_to_the_error_stream 0 "$T/errtext" <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    fmt_init(&f, t_store, 64, 2);
    fmt_str(&f, "to the error stream");
    fmt_nl(&f);
    $ret fmt_flush(&f);
}
EOF
printf 'standard\n' > "$T/e"
printf 'error 7\n' > "$T/errtext"
mkcase two_descriptors_receive_their_own_text 0 "$T/errtext" <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    $var: Fmt g;
    fmt_init(&f, t_store, 64, 1);
    fmt_init(&g, t_other, 64, 2);
    fmt_str(&f, "standard");
    fmt_nl(&f);
    fmt_str(&g, "error ");
    fmt_u64(&g, 7);
    fmt_nl(&g);
    fmt_flush(&g);
    $ret fmt_flush(&f);
}
EOF
printf -- '-9\n0\n' > "$T/e"
mkcase flush_to_a_closed_descriptor_returns_the_negative_error_and_clears_the_buffer <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    $var: Fmt g;
    fmt_init(&f, t_store, 8, 99);
    fmt_init(&g, t_other, 100, 1);
    fmt_str(&f, "abc");
    fmt_i64(&g, fmt_flush(&f));
    fmt_nl(&g);
    fmt_u64(&g, f.len);
    fmt_nl(&g);
    $ret fmt_flush(&g);
}
EOF
printf -- '-9\nok\n' > "$T/e"
mkcase a_failed_flush_loses_the_text_and_the_formatter_keeps_working <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    $var: Fmt g;
    fmt_init(&f, t_store, 4, 99);
    fmt_init(&g, t_other, 100, 1);
    fmt_str(&f, "abcdefghijkl");
    fmt_str(&f, "mn");
    fmt_i64(&g, fmt_flush(&f));
    fmt_nl(&g);
    t_ok(&g);
    $ret fmt_flush(&g);
}
$fn:"t_ok"(&Fmt g) {
    fmt_str(g, "ok");
    fmt_nl(g);
    $ret;
}
EOF
printf -- '-9\n' > "$T/e"
mkcase flush_reports_the_failure_of_the_pending_write_only <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    $var: Fmt g;
    fmt_init(&f, t_store, 16, 99);
    fmt_init(&g, t_other, 100, 1);
    fmt_byte(&f, 'a' as uint8);
    fmt_i64(&g, fmt_flush(&f));
    fmt_nl(&g);
    $ret fmt_flush(&g);
}
EOF
printf -- '-28\n0\n' > "$T/e"
mkcase flush_to_a_full_device_returns_no_space_and_clears_the_buffer <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    $var: Fmt g;
    $var: int64 full <- $sys_open(c"/dev/full", 1, 0);
    fmt_init(&f, t_store, 8, full);
    fmt_init(&g, t_other, 100, 1);
    fmt_str(&f, "abc");
    fmt_i64(&g, fmt_flush(&f));
    fmt_nl(&g);
    fmt_u64(&g, f.len);
    fmt_nl(&g);
    $ret fmt_flush(&g);
}
EOF
printf -- '0\n-28\nready\n' > "$T/e"
mkcase a_direct_write_to_a_full_device_is_dropped_and_the_next_flush_reports_its_own_write <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    $var: Fmt g;
    $var: int64 full <- $sys_open(c"/dev/full", 1, 0);
    fmt_init(&f, t_store, 4, full);
    fmt_init(&g, t_other, 100, 1);
    fmt_str(&f, "a string longer than four");
    fmt_i64(&g, fmt_flush(&f));
    fmt_nl(&g);
    fmt_str(&f, "xy");
    fmt_i64(&g, fmt_flush(&f));
    fmt_nl(&g);
    fmt_str(&g, "ready");
    fmt_nl(&g);
    $ret fmt_flush(&g);
}
EOF
printf 'ok\n' > "$T/e"
mkcase writing_to_dev_null_succeeds_for_every_size <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    $var: Fmt g;
    $var: int64 sink <- $sys_open(c"/dev/null", 1, 0);
    $var: int64 bad <- 0;
    $var: uint64 n <- 0;
    fmt_init(&f, t_store, 16, sink);
    fmt_init(&g, t_other, 100, 1);
    t_fill_pattern();
    $while (n < 100) {
        fmt_str(&f, t_text[0:n * 100]);
        $if (fmt_flush(&f) != 0) {
            bad += 1;
        }
        n += 1;
    }
    $if (bad == 0) {
        fmt_str(&g, "ok");
        fmt_nl(&g);
    }
    $ret fmt_flush(&g);
}
$fn:"t_fill_pattern"() {
    $var: uint64 i <- 0;
    $while (i < 10000) {
        t_text[i] <- 'z';
        i += 1;
    }
    $ret;
}
EOF
printf 'a b\n' > "$T/e"
mkcase a_formatter_passed_through_helper_functions_is_shared_not_copied <<'EOF'
$fn:"put_word"(&Fmt f, str w) {
    fmt_str(f, w);
    fmt_byte(f, ' ' as uint8);
    $ret;
}
$fn:"put_two"(&Fmt f) {
    put_word(f, "a");
    put_word(f, "b");
    $ret;
}
$fn:"main"() -> int64 {
    $var: Fmt f;
    fmt_init(&f, t_store, 64, 1);
    put_two(&f);
    f.len <- f.len - 1;
    fmt_nl(&f);
    $ret fmt_flush(&f);
}
EOF
printf 'r=7\nr=8\n' > "$T/e"
mkcase two_formatters_in_one_function_do_not_interfere <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    $var: Fmt g;
    fmt_init(&f, t_store, 64, 1);
    fmt_init(&g, t_other, 64, 1);
    fmt_str(&f, "r=");
    fmt_str(&g, "r=");
    fmt_u64(&f, 7);
    fmt_u64(&g, 8);
    fmt_nl(&f);
    fmt_nl(&g);
    fmt_flush(&f);
    $ret fmt_flush(&g);
}
EOF
printf '32\n' > "$T/e"
mkcase the_record_has_the_natural_size <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    fmt_init(&f, t_store, 64, 1);
    fmt_u64(&f, $sizeof(Fmt));
    fmt_nl(&f);
    $ret fmt_flush(&f);
}
EOF
